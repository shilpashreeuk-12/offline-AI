from app import app, db, Note, Flashcard, extract_text, generate_flashcards, os
import requests

def retroactive_fix():
    with app.app_context():
        notes = Note.query.all()
        print(f"Checking {len(notes)} notes for missing flashcards...")
        
        for n in notes:
            # Check if flashcards already exist
            existing = Flashcard.query.filter_by(note_id=n.id).first()
            if not existing:
                print(f"Generating flashcards for Note: {n.title}...")
                file_path = os.path.join(app.config['UPLOAD_FOLDER'], n.file_url)
                content = extract_text(file_path)
                if content:
                    generate_flashcards(n.id, content)
                    print(f"SUCCESS: Flashcards generated for {n.title}")
                else:
                    print(f"FAIL: No text found in {n.file_url}")
            else:
                print(f"SKIP: Note {n.title} already has flashcards.")

if __name__ == "__main__":
    retroactive_fix()
