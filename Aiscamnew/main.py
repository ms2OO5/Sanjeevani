from fastapi import FastAPI
from pydantic import BaseModel
import pandas as pd
import joblib
from datetime import datetime, timedelta
from sklearn.feature_extraction.text import TfidfVectorizer
import os # Import os module to handle file paths

# --- Configuration ---
MODEL_PATH = "spam_detector_model.pkl"
TFIDF_PATH = "tfidf_vectorizer.pkl"
REPORTS_CSV = "reports.csv" # Assuming reports.csv is in the same directory

# Spam keywords (should be consistent with train_model.py)
SPAM_KEYWORDS = ['win', 'lottery', 'cash', 'free', 'urgent', 'claim', 'offer', 'prize', 'congratulations']

# --- Load Trained Model and TF-IDF Vectorizer ---
# It's crucial to load the *trained* TF-IDF vectorizer, not fit it again.
try:
    model = joblib.load(MODEL_PATH)
    print(f"Successfully loaded trained model from {MODEL_PATH}")
except FileNotFoundError:
    print(f"Error: Model file not found at {MODEL_PATH}. Please ensure 'train_model.py' has been run to create it.")
    exit() # Exit if model is not found, as the app cannot function without it

try:
    tfidf = joblib.load(TFIDF_PATH)
    print(f"Successfully loaded TF-IDF vectorizer from {TFIDF_PATH}")
except FileNotFoundError:
    print(f"Error: TF-IDF vectorizer file not found at {TFIDF_PATH}. Please ensure 'train_model.py' has been run to create it.")
    exit() # Exit if TF-IDF is not found

# --- Load Reports Data (for historical context) ---
# This DataFrame is used to calculate historical features for incoming requests.
try:
    reports_df = pd.read_csv(REPORTS_CSV)
    reports_df['timestamp'] = pd.to_datetime(reports_df['timestamp'])
    reports_df['message'] = reports_df['message'].fillna("") # Handle potential NaN messages
    print(f"Successfully loaded {len(reports_df)} historical reports from {REPORTS_CSV}")
except FileNotFoundError:
    print(f"Error: Reports CSV file not found at {REPORTS_CSV}. Cannot calculate historical features.")
    reports_df = pd.DataFrame(columns=['number', 'message', 'is_call', 'is_spam', 'timestamp']) # Create empty df
    print("Proceeding with an empty historical reports DataFrame. Historical features will be zero.")

# --- FastAPI setup ---
app = FastAPI(
    title="Spam Detector API",
    description="API for predicting if a message is spam based on its content and historical data."
)

# --- Input schema ---
class ReportInput(BaseModel):
    number: str
    message: str
    # You might want to add 'timestamp' here if the client provides it,
    # otherwise, use datetime.now() for the prediction time.

@app.post("/predict", summary="Predict if a message is spam")
def predict_spam(report: ReportInput):
    """
    Receives a message and phone number, calculates features, and predicts
    if the message is spam.
    """
    number = report.number
    message = report.message.lower()
    current_prediction_time = datetime.now() # Timestamp for calculating 'recent_spam_count'

    # --- Calculate Historical Features from reports_df ---
    # Filter historical data for the specific number
    group_for_prediction = reports_df[reports_df['number'] == number]

    # Calculate spam_count and ham_count for the given number
    spam_count = group_for_prediction[group_for_prediction['is_spam'] == True].shape[0]
    ham_count = group_for_prediction[group_for_prediction['is_spam'] == False].shape[0]

    # Calculate recent_spam_count (e.g., in the last 7 days)
    cutoff_recent = current_prediction_time - timedelta(days=7)
    recent_spam_count = group_for_prediction[
        (group_for_prediction['is_spam'] == True) &
        (group_for_prediction['timestamp'] > cutoff_recent)
    ].shape[0]

    # Calculate keyword hits for the current message
    keyword_hits = sum(1 for word in SPAM_KEYWORDS if word in message)

    # --- Prepare Combined Message for TF-IDF ---
    # This combines historical messages from the number with the current message
    # to maintain consistency with how TF-IDF was trained.
    historical_messages_for_number = group_for_prediction['message'].dropna().values.tolist()
    combined_messages_for_tfidf = " ".join(historical_messages_for_number + [message])

    # --- Create Feature DataFrame ---
    features = pd.DataFrame([{
        "spam_count": spam_count,
        "ham_count": ham_count,
        "recent_spam_count": recent_spam_count,
        "keyword_hits": keyword_hits
    }])

    # Transform the combined message using the *loaded* TF-IDF vectorizer
    tfidf_features = tfidf.transform([combined_messages_for_tfidf]).toarray()
    tfidf_df = pd.DataFrame(tfidf_features, columns=tfidf.get_feature_names_out())

    # Combine basic features + tf-idf features
    input_data = pd.concat([features, tfidf_df], axis=1)

    # Ensure all required columns exist and are in the correct order for the model
    # This step is crucial if the TF-IDF vocabulary or other features change slightly
    # between training and prediction, ensuring the input matches the model's
    # 'feature_names_in_'.
    for col in model.feature_names_in_:
        if col not in input_data.columns:
            input_data[col] = 0 # Add missing columns with a default value (e.g., 0)
    input_data = input_data[model.feature_names_in_] # Reorder columns to match training order

    # --- Predict ---
    prediction = model.predict(input_data)[0]
    return {"is_spam": bool(prediction)}

# Optional: Add a root endpoint for basic health check
@app.get("/")
def read_root():
    return {"message": "Spam Detector API is running!"}
