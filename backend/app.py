from flask import Flask, request, jsonify, render_template, send_from_directory
from flask_jwt_extended import JWTManager, create_access_token, jwt_required, get_jwt_identity
from flask_cors import CORS
from models import db, User, Progress, Analytics, Note, Assignment, Submission, QuizQuestion, Flashcard
import os
import json
from datetime import datetime
import uuid
import requests
from pypdf import PdfReader

app = Flask(__name__)
app.config['SQLALCHEMY_DATABASE_URI'] = 'sqlite:///vidyodaya_prod.db'
app.config['JWT_SECRET_KEY'] = 'edge-computing-rural-learning-2026'
app.config['SQLALCHEMY_TRACK_MODIFICATIONS'] = False
app.config['UPLOAD_FOLDER'] = 'uploads'

if not os.path.exists(app.config['UPLOAD_FOLDER']):
    os.makedirs(app.config['UPLOAD_FOLDER'])

db.init_app(app)
jwt = JWTManager(app)
CORS(app)

with app.app_context():
    db.create_all()

def extract_text(file_path):
    if file_path.endswith('.pdf'):
        reader = PdfReader(file_path)
        text = ""
        for page in reader.pages:
            text += page.extract_text()
        return text
    elif file_path.endswith(('.txt', '.md')):
        with open(file_path, 'r') as f:
            return f.read()
    return ""

def generate_ai_quiz(note_id, text_content):
    if not text_content: return
    
    # 8-PASS GENERATOR (High-Resilience Iterative Approach)
    questions_generated = 0
    attempts = 0
    max_attempts = 15 # Avoid infinite loops but allow retries
    
    # Divide text into segments for better coverage
    segments = [text_content[i:i+3000] for i in range(0, len(text_content), 1000)]
    
    while questions_generated < 8 and attempts < max_attempts:
        attempts += 1
        seg_index = attempts % len(segments)
        
        prompt = f"""
        Generate a high-quality 10th-grade Multiple Choice Question based on this educational segment. 
        Focus on important facts and concepts. Ensure it is unique.
        
        FORMAT (JSON ONLY): {{"question": "..", "A": "..", "B": "..", "C": "..", "D": "..", "answer": "A/B/C/D"}}
        
        TEXT SEGMENT: {segments[seg_index]}
        """
        
        try:
            response = requests.post('http://localhost:11434/api/generate', 
                json={
                    "model": "gemma:2b",
                    "prompt": prompt,
                    "stream": False,
                    "format": "json"
                }, timeout=90)
            
            if response.status_code == 200:
                result = response.json()
                item = json.loads(result['response'])
                
                # Unwrap list if necessary
                if isinstance(item, list): item = item[0]
                
                # Validate keys
                required = ['question', 'A', 'B', 'C', 'D', 'answer']
                if all(k in item for k in required):
                    q = QuizQuestion(
                        note_id=note_id,
                        question_text=item['question'],
                        option_a=item['A'],
                        option_b=item['B'],
                        option_c=item['C'],
                        option_d=item['D'],
                        correct_answer=item['answer'][0].upper() # Ensure single letter
                    )
                    db.session.add(q)
                    db.session.commit()
                    questions_generated += 1
                    print(f"PASS {attempts}: Generated Q{questions_generated} for Note {note_id}")
                else:
                    print(f"PASS {attempts}: Invalid JSON structure. Retrying...")
        except Exception as e:
            print(f"PASS {attempts} Error: {e}")
            # Continue trying instead of breaking

def generate_flashcards(note_id, text_content):
    if not text_content: return
    
    # Generate 5 key flashcards for active recall
    attempts = 0
    cards_generated = 0
    while cards_generated < 5 and attempts < 10:
        attempts += 1
        prompt = f"""
        Extract one key concept from this text and create a flashcard.
        FRONT: Term or short question
        BACK: Concise definition or answer
        
        FORMAT (JSON ONLY): {{"front": "..", "back": ".."}}
        
        TEXT: {text_content[:3000]}
        """
        try:
            response = requests.post('http://localhost:11434/api/generate', 
                json={
                    "model": "gemma:2b",
                    "prompt": prompt,
                    "stream": False,
                    "format": "json"
                }, timeout=60)
            if response.status_code == 200:
                result = response.json()
                item = json.loads(result['response'])
                if isinstance(item, list): item = item[0]
                if 'front' in item and 'back' in item:
                    fc = Flashcard(note_id=note_id, front=item['front'], back=item['back'])
                    db.session.add(fc)
                    db.session.commit()
                    cards_generated += 1
                    print(f"Generated Flashcard {cards_generated}")
        except: continue

# --- AUTH & CONTENT ---
@app.route('/register', methods=['POST'])
def register():
    data = request.json
    if User.query.filter_by(username=data['username']).first():
        return jsonify({"msg": "Username exists"}), 400
    
    user = User(
        username=data['username'],
        role=data.get('role', 'student')
    )
    user.set_password(data['password'])
    db.session.add(user)
    db.session.commit()
    return jsonify({"msg": "Created"}), 201

@app.route('/login', methods=['POST'])
def login():
    data = request.json
    user = User.query.filter_by(username=data['username']).first()
    if user and user.check_password(data['password']):
        token = create_access_token(identity=str(user.id))
        return jsonify({
            "access_token": token, 
            "role": user.role,
            "name": user.username # Use username as fallback for name
        })
    return jsonify({"msg": "Failed"}), 401

@app.route('/upload-notes', methods=['POST'])
@jwt_required()
def upload_notes():
    identity = str(get_jwt_identity())
    file = request.files['file']
    filename = f"{uuid.uuid4()}_{file.filename}"
    file_path = os.path.join(app.config['UPLOAD_FOLDER'], filename)
    file.save(file_path)
    
    note = Note(
        teacher_id=int(identity) if identity != '999' else 999,
        title=request.form.get('title', 'Untitled'),
        file_url=filename,
        category=request.form.get('category', 'General')
    )
    db.session.add(note)
    db.session.commit()

    content = extract_text(file_path)
    if content:
        generate_ai_quiz(note.id, content)
        generate_flashcards(note.id, content)

    return jsonify({"msg": "Uploaded, Quiz and Flashcards generated!"}), 201

@app.route('/get-quizzes/<int:note_id>', methods=['GET'])
@jwt_required()
def get_quizzes(note_id):
    questions = QuizQuestion.query.filter_by(note_id=note_id).all()
    return jsonify([{
        "id": q.id,
        "question": q.question_text,
        "options": [q.option_a, q.option_b, q.option_c, q.option_d],
        "answer": q.correct_answer
    } for q in questions])

@app.route('/get-content', methods=['GET'])
@jwt_required()
def get_content():
    notes = Note.query.order_by(Note.timestamp.desc()).all()
    return jsonify([{
        "id": n.id,
        "title": n.title,
        "url": f"/download/{n.file_url}",
        "category": n.category,
        "date": n.timestamp.isoformat(),
        "has_quiz": QuizQuestion.query.filter_by(note_id=n.id).first() is not None,
        "has_flashcards": Flashcard.query.filter_by(note_id=n.id).first() is not None
    } for n in notes])

@app.route('/get-flashcards/<int:note_id>', methods=['GET'])
@jwt_required()
def get_flashcards(note_id):
    cards = Flashcard.query.filter_by(note_id=note_id).all()
    return jsonify([{
        "id": c.id,
        "front": c.front,
        "back": c.back
    } for c in cards])

@app.route('/download/<filename>')
def download_file(filename):
    return send_from_directory(app.config['UPLOAD_FOLDER'], filename)

@app.route('/delete-material/<int:note_id>', methods=['DELETE'])
@jwt_required()
def delete_material(note_id):
    note = Note.query.get(note_id)
    if not note:
        return jsonify({"msg": "Not found"}), 404
        
    # Delete associated assets
    QuizQuestion.query.filter_by(note_id=note_id).delete()
    Flashcard.query.filter_by(note_id=note_id).delete()
    
    # Delete physical file
    file_path = os.path.join(app.config['UPLOAD_FOLDER'], note.file_url)
    if os.path.exists(file_path):
        os.remove(file_path)
        
    db.session.delete(note)
    db.session.commit()
    return jsonify({"msg": "Deleted"}), 200

@app.route('/chat', methods=['POST'])
@jwt_required()
def chat():
    data = request.json
    user_query = data.get('message', '')
    note_id = data.get('note_id')
    
    context = ""
    if note_id:
        note = Note.query.get(note_id)
        if note:
            file_path = os.path.join(app.config['UPLOAD_FOLDER'], note.file_url)
            context = extract_text(file_path)
    
    prompt = f"""
    You are 'Vidya', a helpful AI tutor for rural 10th-grade students. 
    Using the provided context, answer the student's question concisely and simply.
    
    CONTEXT: {context[:4000]}
    
    STUDENT: {user_query}
    VIDYA:"""
    
    try:
        response = requests.post('http://localhost:11434/api/generate', 
            json={
                "model": "gemma:2b",
                "prompt": prompt,
                "stream": False
            }, timeout=60)
        
        if response.status_code == 200:
            return jsonify({"response": response.json()['response']})
    except Exception as e:
        return jsonify({"response": "I'm having trouble thinking right now. Please try again later!"}), 500
    
    return jsonify({"response": "I'm a bit sleepy. Can you ask again?"}), 500

@app.route('/sync-progress', methods=['POST'])
@jwt_required()
def sync_progress():
    current_user_id = str(get_jwt_identity())
    data = request.json
    for item in data:
        event_id = item.get('event_id')
        if event_id and Progress.query.filter_by(unique_event_id=event_id).first():
            continue
        new_prog = Progress(
            user_id=int(current_user_id),
            lesson_id=item['lessonId'],
            is_completed=1,
            quiz_score=item['quizScore'],
            unique_event_id=event_id
        )
        db.session.add(new_prog)
    db.session.commit()
    _process_analytics(int(current_user_id))
    return jsonify({"msg": "Sync complete", "rows": len(data)}), 200

def _process_analytics(user_id):
    progs = Progress.query.filter_by(user_id=user_id).all()
    if not progs: return
    avg = sum([p.quiz_score for p in progs]) / len(progs)
    analytics = Analytics.query.filter_by(user_id=user_id).first()
    if not analytics:
        analytics = Analytics(user_id=user_id)
        db.session.add(analytics)
    analytics.avg_score = avg
    analytics.risk_level = "Advanced" if avg > 4 else ("At Risk" if avg < 2.5 else "Average")
    db.session.commit()

@app.route('/teacher-dashboard', methods=['GET'])
@jwt_required()
def dashboard():
    students = User.query.filter_by(role='student').all()
    data = []
    for s in students:
        stat = Analytics.query.filter_by(user_id=s.id).first()
        attempts = Progress.query.filter_by(user_id=s.id).order_by(Progress.timestamp.desc()).all()
        data.append({
            "name": s.username,
            "avg": stat.avg_score if stat else 0,
            "risk": stat.risk_level if stat else "Unknown",
            "attempts": [{
                "lesson": p.lesson_id,
                "score": p.quiz_score,
                "date": p.timestamp.strftime("%d %b, %H:%M")
            } for p in attempts]
        })
    return jsonify(data)

@app.route('/')
def index():
    return render_template('dashboard.html')

@app.route('/master-console')
def master_console():
    users = User.query.all()
    notes = Note.query.all()
    analytics = Analytics.query.all()
    return render_template('master_console.html', users=users, notes=notes, analytics=analytics)

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5001, debug=True)
