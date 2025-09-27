import pandas as pd
import joblib
from datetime import datetime, timedelta
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression # Assuming a classification model
from sklearn.model_selection import train_test_split # For splitting data (optional, but good practice)

# --- Configuration ---
MODEL_PATH = "spam_detector_model.pkl"
TFIDF_PATH = "tfidf_vectorizer.pkl"
REPORTS_CSV = "reports.csv"
SPAM_KEYWORDS = ['win', 'lottery', 'cash', 'free', 'urgent', 'claim', 'offer', 'prize', 'congratulations']

# --- Data Loading ---
try:
    df = pd.read_csv(REPORTS_CSV)
    df['timestamp'] = pd.to_datetime(df['timestamp'])
    print(f"Successfully loaded {len(df)} reports from {REPORTS_CSV}")
except FileNotFoundError:
    print(f"Error: {REPORTS_CSV} not found. Please ensure the CSV file is in the same directory.")
    print("Creating a dummy reports.csv for demonstration.")
    # Create a dummy DataFrame if reports.csv is not found
    data = {
        'number': ['+911111111111', '+912222222222', '+911111111111', '+913333333333', '+912222222222', '+911111111111'],
        'message': [
            "Hello, how are you?",
            "You've won a FREE prize! Claim now!",
            "Just checking in.",
            "URGENT: Your account needs verification.",
            "Did you get the lottery results?",
            "Congratulations! You won cash!"
        ],
        'is_call': [False, False, False, False, False, False],
        'is_spam': [False, True, False, True, True, True],
        'timestamp': [
            datetime.now() - timedelta(days=10),
            datetime.now() - timedelta(days=9),
            datetime.now() - timedelta(days=8),
            datetime.now() - timedelta(days=7),
            datetime.now() - timedelta(days=6),
            datetime.now() - timedelta(days=5)
        ]
    }
    df = pd.DataFrame(data)
    df.to_csv(REPORTS_CSV, index=False)
    print("Dummy reports.csv created.")


# --- Feature Engineering for Training Data ---
print("\n--- Starting Feature Engineering for Training ---")
features_list = []
target_list = []
all_combined_messages = []

# Sort by timestamp to ensure historical context is correct for each row
df_sorted = df.sort_values(by='timestamp').reset_index(drop=True)

for index, row in df_sorted.iterrows():
    current_number = row['number']
    current_message = row['message']
    current_timestamp = row['timestamp']
    current_is_spam = row['is_spam']

    # Get historical data for the current number up to the current timestamp
    # Exclude the current message itself from historical counts to prevent data leakage
    historical_group = df_sorted[
        (df_sorted['number'] == current_number) &
        (df_sorted['timestamp'] < current_timestamp)
    ]

    spam_count = historical_group[historical_group['is_spam'] == True].shape[0]
    ham_count = historical_group[historical_group['is_spam'] == False].shape[0]

    cutoff_recent = current_timestamp - timedelta(days=7)
    recent_spam_count = historical_group[
        (historical_group['is_spam'] == True) &
        (historical_group['timestamp'] > cutoff_recent)
    ].shape[0]

    keyword_hits = sum(1 for word in SPAM_KEYWORDS if word in str(current_message).lower())

    # Combine historical messages for the current number with the current message
    historical_messages_for_number = historical_group['message'].dropna().values.tolist()
    combined_messages = " ".join(historical_messages_for_number + [str(current_message)])

    features_list.append({
        "spam_count": spam_count,
        "ham_count": ham_count,
        "recent_spam_count": recent_spam_count,
        "keyword_hits": keyword_hits,
        "combined_message": combined_messages # Store for TF-IDF fitting
    })
    target_list.append(current_is_spam)
    all_combined_messages.append(combined_messages) # Collect all combined messages for global TF-IDF fitting

X_raw = pd.DataFrame(features_list)
y_train = pd.Series(target_list, name='is_spam')

# --- TF-IDF Vectorizer Training ---
print("Fitting TF-IDF Vectorizer...")
tfidf = TfidfVectorizer(max_features=100) # Use the same max_features as in original script
X_tfidf = tfidf.fit_transform(X_raw['combined_message'].fillna('')).toarray()
X_tfidf_df = pd.DataFrame(X_tfidf, columns=tfidf.get_feature_names_out())
print("TF-IDF Vectorizer fitted.")

# Combine basic features + tf-idf
X_train = pd.concat([X_raw.drop(columns=['combined_message']), X_tfidf_df], axis=1)

# --- Model Training ---
print("Training the Spam Detector Model...")
model = LogisticRegression(max_iter=1000, random_state=42) # Using Logistic Regression as an example
model.fit(X_train, y_train)
print("Model training complete. 🎉")

# --- Save Model and TF-IDF Vectorizer ---
print(f"\nSaving trained model to {MODEL_PATH}...")
joblib.dump(model, MODEL_PATH)
print(f"Model saved successfully! ✅")

print(f"Saving fitted TF-IDF Vectorizer to {TFIDF_PATH}...")
joblib.dump(tfidf, TFIDF_PATH)
print(f"TF-IDF Vectorizer saved successfully! ✅")

# --- Example Prediction using Saved Assets ---
print("\n--- Performing Example Prediction using Saved Model and TF-IDF ---")

# Load trained model and TF-IDF vectorizer
try:
    loaded_model = joblib.load(MODEL_PATH)
    loaded_tfidf = joblib.load(TFIDF_PATH)
    print("Loaded model and TF-IDF vectorizer for prediction.")
except FileNotFoundError:
    print("Error: Saved model or TF-IDF vectorizer not found. Please run the training section first.")
    exit()

# Simulated new report for prediction
new_number = "+911234567890"
new_message = "Congratulations! You’ve won ₹1,00,000 cash. Claim your prize now!"
is_call = False
timestamp_new_report = datetime.now()

# Calculate historical stats for the new number from the full dataset
group_for_prediction = df[df['number'] == new_number]
spam_count_pred = group_for_prediction[group_for_prediction['is_spam'] == True].shape[0]
ham_count_pred = group_for_prediction[group_for_prediction['is_spam'] == False].shape[0]

cutoff_pred = timestamp_new_report - timedelta(days=7)
recent_spam_count_pred = group_for_prediction[
    (group_for_prediction['is_spam'] == True) &
    (group_for_prediction['timestamp'] > cutoff_pred)
].shape[0]

keyword_hits_pred = sum(1 for word in SPAM_KEYWORDS if word in new_message.lower())

# Combine messages for the new number, including the new message itself
combined_messages_pred = " ".join(group_for_prediction['message'].dropna().values.tolist() + [new_message])

# Transform combined message using the loaded TF-IDF vectorizer
tfidf_vector_pred = loaded_tfidf.transform([combined_messages_pred]).toarray()

# Create full feature vector for prediction
input_features_pred = pd.DataFrame([{
    "spam_count": spam_count_pred,
    "ham_count": ham_count_pred,
    "recent_spam_count": recent_spam_count_pred,
    "keyword_hits": keyword_hits_pred
}])

# Combine basic features + tf-idf
full_input_pred = pd.concat([input_features_pred, pd.DataFrame(tfidf_vector_pred, columns=loaded_tfidf.get_feature_names_out())], axis=1)

# Match the input columns with model's expected features
# (fill missing ones if tf-idf vocab changed or features are missing)
for col in loaded_model.feature_names_in_:
    if col not in full_input_pred.columns:
        full_input_pred[col] = 0
full_input_pred = full_input_pred[loaded_model.feature_names_in_] # reorder columns

# Predict
prediction = loaded_model.predict(full_input_pred)[0]

print(f"\n🔍 Prediction for {new_number} with message: '{new_message}'")
print(f"Result: {'SPAM 🚫' if prediction else 'Not Spam ✅'}")
