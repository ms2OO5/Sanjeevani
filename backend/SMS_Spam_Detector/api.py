from flask import Flask, request, jsonify
import joblib
import re
import nltk
from nltk.corpus import stopwords
from nltk.stem import WordNetLemmatizer
from flask_cors import CORS

# Load model and vectorizer
model = joblib.load('models/logistic_regression_spam_detector.joblib')
tfidf_vectorizer = joblib.load('models/tfidf_vectorizer.joblib')

# Setup NLTK
lemmatizer = WordNetLemmatizer()
stop_words = set(stopwords.words('english')) - {'not', 'no', 'you', 'i'}

def preprocess_text(text):
    text = re.sub(r'http\S+|www\S+|https\S+', ' URL ', text)
    text = re.sub(r'\d+', ' NUMBER ', text)
    text = re.sub(r'[^a-zA-Z\s]', '', text).lower()
    words = nltk.word_tokenize(text)
    words = [lemmatizer.lemmatize(word) for word in words if word not in stop_words]
    return ' '.join(words)

# Create Flask app
app = Flask(__name__)
CORS(app)  # Allow CORS for mobile/web access

@app.route('/predict', methods=['POST'])
def predict():
    data = request.get_json()

    message = data.get('message', '')
    phone = data.get('phone', '')

    scam_score = 0

    # Phone-based heuristics
    if phone:
        if phone.startswith("9"):
            scam_score += 30
        if len(phone) < 10 or len(phone) > 12:
            scam_score += 20
        if any(pattern in phone for pattern in ["666", "000"]):
            scam_score += 25

    # ML-based prediction
    if message:
        processed = preprocess_text(message)
        vector = tfidf_vectorizer.transform([processed])
        prob = model.predict_proba(vector)[0][1]
        scam_score += int(prob * 100)

    scam_score = min(scam_score, 100)
    is_scam = scam_score >= 60

    return jsonify({
        'scamScore': scam_score,
        'isScam': is_scam
    })

if __name__ == '__main__':
    app.run(debug=True)
