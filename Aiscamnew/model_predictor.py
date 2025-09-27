import joblib
import os

# Load model and vectorizer
model_path = "spam_detector_model.pkl"
if not os.path.exists(model_path):
    raise FileNotFoundError("Trained model file not found.")

model = joblib.load(model_path)

def predict_message_spam(text: str) -> bool:
    prediction = model.predict([text])
    return prediction[0] == 1
