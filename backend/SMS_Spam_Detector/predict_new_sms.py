import joblib
import re
import nltk
from nltk.corpus import stopwords
from nltk.stem import WordNetLemmatizer
from sklearn.exceptions import NotFittedError

# --- NLTK Data Download Check ---
try:
    stopwords.words('english')
    nltk.data.find('tokenizers/punkt')
    nltk.data.find('corpora/wordnet')
    nltk.data.find('corpora/omw-1.4')
except LookupError:
    print("NLTK data not found. Downloading...")
    nltk.download('stopwords')
    nltk.download('punkt')
    nltk.download('wordnet')
    nltk.download('omw-1.4')
    print("NLTK data download complete.")

# Initialize NLP tools
lemmatizer = WordNetLemmatizer()

# Use a minimal custom stopword list (to preserve important words like 'not', 'you', etc.)
custom_stopwords = set(stopwords.words('english')) - set(['not', 'no', 'nor', 'you', 'i', 'me', 'my'])

def preprocess_text(text):
    """
    Clean and preprocess SMS text (used for both training and prediction).
    """
    if not isinstance(text, str):
        text = str(text)

    text = re.sub(r'http\S+|www\S+|https\S+', ' URL ', text)      # Replace links
    text = re.sub(r'\d+', ' NUMBER ', text)                       # Replace digits
    text = re.sub(r'[^a-zA-Z\s]', ' ', text)                      # Remove special chars
    text = text.lower()                                           # Lowercase

    tokens = nltk.word_tokenize(text)
    tokens = [lemmatizer.lemmatize(word) for word in tokens if word not in custom_stopwords]
    return ' '.join(tokens)

# --- Load Model and TF-IDF Vectorizer ---
try:
    model = joblib.load('models/logistic_regression_spam_detector.joblib')
    tfidf_vectorizer = joblib.load('models/tfidf_vectorizer.joblib')
    print("✅ Model and TF-IDF Vectorizer loaded successfully.")
except FileNotFoundError as e:
    print("❌ Error loading model/vectorizer:", e)
    print("Make sure the following files exist in 'models/':")
    print(" - logistic_regression_spam_detector.joblib")
    print(" - tfidf_vectorizer.joblib")
    exit()

def predict_sms_type(sms_text, threshold=0.7):
    """
    Predicts whether an SMS is 'Ham' or 'Spam' using probability threshold.
    """
    try:
        processed_sms = preprocess_text(sms_text)
        sms_vector = tfidf_vectorizer.transform([processed_sms])
        proba = model.predict_proba(sms_vector)[0][1]  # Probability it's spam

        print(f"🔍 Debug: Spam probability = {proba:.4f}")

        return "Spam" if proba >= threshold else "Ham"

    except NotFittedError:
        print("❌ The model or vectorizer is not properly fitted.")
        return "Error"
    except Exception as e:
        print("❌ Unexpected error during prediction:", e)
        return "Error"

# --- Run Predictions on New Messages ---
print("\n📨 --- Predicting SMS Types ---")
messages = [
    "Claim your prize now! Visit our website at URL and enter code NUMBER.",
    "Hi, are you free for a call later today?",
    "Congratulations! You've been selected for a free gift card. Reply YES to claim.",
    "Just checking in – how are you feeling today?",
    "URGENT! Your account is compromised. Reset password immediately!"
]

for msg in messages:
    result = predict_sms_type(msg)
    print(f"📩 '{msg}' → Predicted as: {result}")
