from app import app, db, Note, QuizQuestion, extract_text, generate_ai_quiz
import os

with app.app_context():
    # Clear existing to upgrade to 8 questions
    db.session.query(QuizQuestion).delete()
    db.session.commit()
    
    notes = Note.query.all()
    for n in notes:
        file_path = os.path.join(app.config['UPLOAD_FOLDER'], n.file_url)
        print(f"Generating 8-question quiz for: {n.title}...")
        content = extract_text(file_path)
        if content:
            generate_ai_quiz(n.id, content)
        else:
            print(f"No text extracted for {n.title}")
