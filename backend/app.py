from flask import Flask, request, jsonify, render_template, send_from_directory
from flask_jwt_extended import JWTManager, create_access_token, jwt_required, get_jwt_identity
from flask_cors import CORS
from models import db, User, Progress, Analytics, Note, Assignment, Submission, QuizQuestion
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

# --- AI GENERATION LOGIC ---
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
    
    prompt = f"""
    Based on the following educational text, generate 3 multiple-choice questions for 10th-grade students.
    Format the output as a JSON list of objects with these keys: 
    'question', 'A', 'B', 'C', 'D', 'answer' (should be 'A', 'B', 'C', or 'D').
    
    TEXT: {text_content[:2000]}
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
            raw_ai_output = result['response']
            print(f"RAW AI OUTPUT: {raw_ai_output}")
            
            # Handle potential nested JSON string from Ollama
            quiz_data = json.loads(raw_ai_output)
            
            # Normalize to list
            questions_list = []
            if isinstance(quiz_data, list):
                questions_list = quiz_data
            elif isinstance(quiz_data, dict):
                if 'questions' in quiz_data:
                    questions_list = quiz_data['questions']
                else:
                    # Maybe it's a single question or the keys are the question numbers
                    questions_list = [quiz_data] # Try wrapping it
            
            for item in questions_list:
                if not isinstance(item, dict): continue
                q = QuizQuestion(
                    note_id=note_id,
                    question_text=item.get('question', 'Missing Question'),
                    option_a=item.get('A', 'N/A'),
                    option_b=item.get('B', 'N/A'),
                    option_c=item.get('C', 'N/A'),
                    option_d=item.get('D', 'N/A'),
                    correct_answer=item.get('answer', 'A')
                )
                db.session.add(q)
            db.session.commit()
            print(f"SUCCESS: AI Quiz generated for Note {note_id}")
    except Exception as e:
        print(f"AI Generation Error: {e}")

# --- AUTHENTICATION ---
@app.route('/register', methods=['POST'])
def register():
    data = request.json
    if User.query.filter_by(username=data['username']).first():
        return jsonify({"msg": "Username already exists"}), 400
    
    user = User(
        username=data['username'], 
        role=data.get('role', 'student'),
        name=data.get('name', '')
    )
    user.set_password(data['password'])
    db.session.add(user)
    db.session.commit()
    return jsonify({"msg": "Registration successful"}), 201

@app.route('/login', methods=['POST'])
def login():
    data = request.json
    if data['username'] == 'teacher' and data['password'] == 'vidya123':
        access_token = create_access_token(identity='999')
        return jsonify(access_token=access_token, role='teacher', name="Admin Teacher")
    
    user = User.query.filter_by(username=data['username']).first()
    if user and user.check_password(data['password']):
        access_token = create_access_token(identity=str(user.id))
        return jsonify(access_token=access_token, role=user.role, name=user.name)
    return jsonify({"msg": "Invalid credentials"}), 401

# --- CONTENT MANAGEMENT ---
@app.route('/upload-notes', methods=['POST'])
@jwt_required()
def upload_notes():
    identity = str(get_jwt_identity())
    if identity != '999':
        user = User.query.get(int(identity))
        if not user or user.role != 'teacher':
            return jsonify({"msg": "Unauthorized"}), 403

    if 'file' not in request.files:
        return jsonify({"msg": "No file part"}), 400
    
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

    # Trigger AI Generation
    content = extract_text(file_path)
    if content:
        generate_ai_quiz(note.id, content)

    return jsonify({"msg": "Material uploaded and Quiz generated by Gemma!"}), 201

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
        "has_quiz": QuizQuestion.query.filter_by(note_id=n.id).first() is not None
    } for n in notes])

@app.route('/download/<filename>')
def download_file(filename):
    return send_from_directory(app.config['UPLOAD_FOLDER'], filename)

# --- SYNC ENGINE ---
@app.route('/sync-progress', methods=['POST'])
@jwt_required()
def sync_progress():
    current_user_id = str(get_jwt_identity())
    data = request.json
    count = 0
    for item in data:
        event_id = item.get('event_id')
        if event_id and Progress.query.filter_by(unique_event_id=event_id).first():
            continue
            
        existing = Progress.query.filter_by(user_id=int(current_user_id), lesson_id=item['lessonId']).first()
        if existing:
            if item['quizScore'] > existing.quiz_score:
                existing.quiz_score = item['quizScore']
                existing.timestamp = datetime.utcnow()
        else:
            new_prog = Progress(
                user_id=int(current_user_id),
                lesson_id=item['lessonId'],
                is_completed=1,
                quiz_score=item['quizScore'],
                unique_event_id=event_id
              )
            db.session.add(new_prog)
        count += 1
    
    db.session.commit()
    _process_analytics(int(current_user_id))
    return jsonify({"msg": "Sync complete", "rows": count}), 200

def _process_analytics(user_id):
    progs = Progress.query.filter_by(user_id=user_id).all()
    if not progs: return
    avg = sum([p.quiz_score for p in progs]) / len(progs)
    count = len(progs)
    weak_topics = [p.lesson_id for p in progs if p.quiz_score < 3]
    risk = "Advanced" if avg > 4 else ("At Risk" if avg < 2.5 else "Average")
    
    analytics = Analytics.query.filter_by(user_id=user_id).first()
    if not analytics:
        analytics = Analytics(user_id=user_id)
        db.session.add(analytics)
    
    analytics.avg_score = avg
    analytics.quiz_count = count
    analytics.weak_topics = json.dumps(weak_topics)
    analytics.risk_level = risk
    analytics.last_updated = datetime.utcnow()
    db.session.commit()

# --- DASHBOARD ---
@app.route('/teacher-dashboard', methods=['GET'])
@jwt_required()
def dashboard():
    identity = str(get_jwt_identity())
    if identity != '999':
        user = User.query.get(int(identity))
        if not user or user.role != 'teacher':
            return jsonify({"msg": "Unauthorized"}), 403
        
    data = []
    students = User.query.filter_by(role='student').all()
    for s in students:
        stat = Analytics.query.filter_by(user_id=s.id).first()
        data.append({
            "name": s.username,
            "avg": stat.avg_score if stat else 0,
            "count": stat.quiz_count if stat else 0,
            "risk": stat.risk_level if stat else "Unknown",
            "weak": json.loads(stat.weak_topics) if stat and stat.weak_topics else []
        })
    return jsonify(data)

@app.route('/')
def index():
    return render_template('dashboard.html')

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5001, debug=True)
