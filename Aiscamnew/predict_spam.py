import pandas as pd
import joblib
from datetime import datetime, timedelta
from sklearn.feature_extraction.text import TfidfVectorizer

# Load trained model and TF-IDF vectorizer
model = joblib.load("spam_detector_model.pkl")

# (Optional) Load reports.csv if needed for past context
df = pd.read_csv("reports.csv")
df['timestamp'] = pd.to_datetime(df['timestamp'])

# Spam keywords
SPAM_KEYWORDS = ['win', 'lottery', 'cash', 'free', 'urgent', 'claim', 'offer', 'prize', 'congratulations']

# Simulated new report for prediction
new_number = "+911234567890"
new_message = "Congratulations! You’ve won ₹1,00,000 cash."
is_call = False
timestamp = datetime.now()

# Calculate historical stats from dataset
group = df[df['number'] == new_number]
spam_count = group[group['is_spam'] == True].shape[0]
ham_count = group[group['is_spam'] == False].shape[0]

cutoff = datetime.now() - timedelta(days=7)
recent_spam_count = group[(group['is_spam'] == True) & (group['timestamp'] > cutoff)].shape[0]

keyword_hits = sum(1 for word in SPAM_KEYWORDS if word in new_message.lower())
combined_messages = " ".join(group['message'].dropna().values.tolist() + [new_message])

# Rebuild TF-IDF using the same vocab used during training
tfidf = TfidfVectorizer(max_features=100)
df_all_msgs = df.groupby('number')['message'].apply(lambda x: ' '.join(x.dropna())).reset_index()
tfidf.fit(df_all_msgs['message'].fillna(''))  # train on known message corpus

tfidf_vector = tfidf.transform([combined_messages]).toarray()

# Create full feature vector
input_features = pd.DataFrame([{
    "spam_count": spam_count,
    "ham_count": ham_count,
    "recent_spam_count": recent_spam_count,
    "keyword_hits": keyword_hits
}])

# Combine basic features + tf-idf
full_input = pd.concat([input_features, pd.DataFrame(tfidf_vector, columns=tfidf.get_feature_names_out())], axis=1)

# Match the input columns with model's expected features
# (fill missing ones if tf-idf vocab changed)
for col in model.feature_names_in_:
    if col not in full_input.columns:
        full_input[col] = 0
full_input = full_input[model.feature_names_in_]  # reorder columns

# Predict
prediction = model.predict(full_input)[0]

print(f"🔍 Prediction for {new_number}: {'SPAM 🚫' if prediction else 'Not Spam ✅'}")
