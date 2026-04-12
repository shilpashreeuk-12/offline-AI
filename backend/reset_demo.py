from app import app, db, User, Progress, Analytics, Note, QuizQuestion, Flashcard
import os, shutil

def reset_for_demo():
    with app.app_context():
        print("🚀 Starting Forensic Demo Reset...")
        
        # 1. Clear Tables (But keep the Teacher/Students users if you want, or clear all)
        # Typically for a demo, you want to keep the accounts so you can log in.
        # We will clear all dynamic data.
        
        Progress.query.delete()
        Analytics.query.delete()
        QuizQuestion.query.delete()
        Flashcard.query.delete()
        Note.query.delete()
        
        db.session.commit()
        print("✅ Database Tables Cleared.")
        
        # 2. Clear Uploads Folder
        upload_folder = app.config['UPLOAD_FOLDER']
        if os.path.exists(upload_folder):
            for filename in os.listdir(upload_folder):
                file_path = os.path.join(upload_folder, filename)
                try:
                    if os.path.isfile(file_path) or os.path.islink(file_path):
                        os.unlink(file_path)
                    elif os.path.isdir(file_path):
                        shutil.rmtree(file_path)
                except Exception as e:
                    print(f'Failed to delete {file_path}. Reason: {e}')
        
        print(f"✅ Uploads Folder ({upload_folder}) Purged.")
        print("🌟 Ready for a fresh Demo!")

if __name__ == "__main__":
    reset_for_demo()
