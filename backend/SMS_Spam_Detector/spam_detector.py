# import nltk
# nltk.download('stopwords')
# nltk.download('punkt')
import pandas as pd
from sklearn.linear_model import LogisticRegression
from sklearn.model_selection import train_test_split
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.naive_bayes import MultinomialNB
from sklearn.metrics import classification_report, accuracy_score
import re
import nltk
from nltk.corpus import stopwords
from nltk.stem import WordNetLemmatizer
# Download NLTK data (run this once)
# You might need to run:
# nltk.download('stopwords')
# nltk.download('punkt')

# --- 1. Load your dataset ---
# Make sure your CSV file is in the same directory as your script,
# or provide the full path to your file.
# Your CSV should have at least two columns:
# one for the message text (e.g., 'text' or 'message')
# and one for the label (e.g., 'label' or 'category', with 'ham'/'spam' values).
try:
    df = pd.read_csv('data/sms_data.csv', encoding='latin1', low_memory=False) # Replace 'sms_data.csv' with your actual file name
    # Rename columns to 'text' and 'label' for consistency if they are different
    # For example, if your columns are 'Message_Content' and 'Spam_Label':
    # df.rename(columns={'Message_Content': 'text', 'Spam_Label': 'label'}, inplace=True)
except FileNotFoundError:
    print("Error: 'sms_data.csv' not found. Please make sure your CSV file is in the correct directory.")
    print("Or replace 'sms_data.csv' with the correct path to your file.")
    exit()

# Ensure the 'label' column contains only 'ham' and 'spam' and convert to numerical (0/1)
df['label'] = df['label'].map({'ham': 0, 'spam': 1})

# Drop any rows with missing values in 'text' or 'label'
df.dropna(subset=['text', 'label'], inplace=True)

# --- 2. Text Preprocessing ---
# Initialize lemmatizer and stopwords
lemmatizer = WordNetLemmatizer()
stop_words = set(stopwords.words('english')) - {'not', 'no', 'you', 'i'}


def preprocess_text(text):
    """
    Cleans and preprocesses the text:
    - Converts input to string to handle potential non-string types
    - Replaces URLs and numbers with placeholders
    - Removes non-alphanumeric characters (after URL/number replacement)
    - Converts to lowercase
    - Tokenizes (splits into words)
    - Removes stopwords
    - Applies lemmatization (reduces words to their dictionary root form)
    """
    if not isinstance(text, str):
        text = str(text)

    # Replace URLs with a placeholder
    text = re.sub(r'http\S+|www\S+|https\S+', 'URL', text)
    # Replace numbers with a placeholder
    text = re.sub(r'\d+', 'NUMBER', text)

    # Remove non-alphanumeric characters (keep spaces) and convert to lowercase
    text = re.sub(r'[^a-zA-Z\s]', '', text).lower()

    # Tokenize the text
    words = nltk.word_tokenize(text)

    # Remove stopwords and apply lemmatization
    words = [lemmatizer.lemmatize(word) for word in words if word not in stop_words]

    # Join words back into a single string
    return ' '.join(words)

# Apply preprocessing to the 'text' column
print("Preprocessing text data...")
df['processed_text'] = df['text'].apply(preprocess_text)
print("Text preprocessing complete.")

# Check class distribution
print("\nClass distribution in dataset:")
print(df['label'].value_counts())

# --- 3. Feature Extraction (Vectorization) ---
# Convert text data into numerical feature vectors using TF-IDF
# TF-IDF (Term Frequency-Inverse Document Frequency) reflects how important a word is to a document
# in a collection or corpus.
print("Vectorizing text data using TF-IDF...")
tfidf_vectorizer = TfidfVectorizer(max_features=5000, ngram_range=(1, 2)) # Includes unigrams and bigrams # You can adjust max_features
X = tfidf_vectorizer.fit_transform(df['processed_text'])
y = df['label']
print("Text vectorization complete.")

# --- 4. Split Data into Training and Testing Sets ---
# Split the dataset into 80% for training and 20% for testing.
# random_state ensures reproducibility.
print("Splitting data into training and testing sets...")
X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2, random_state=42)
print(f"Training set size: {X_train.shape[0]} samples")
print(f"Testing set size: {X_test.shape[0]} samples")
 # Add this import at the top of your script

# --- 5. Train the Machine Learning Model ---
print("Training Logistic Regression model...")
# Using 'liblinear' solver which is good for relatively small datasets and L1/L2 regularization
# max_iter increased to ensure convergence for larger datasets
model = LogisticRegression(solver='liblinear', random_state=42, max_iter=1000)
model.fit(X_train, y_train)
print("Model training complete.")

# --- 6. Evaluate the Model ---
print("\nEvaluating model performance...")
y_pred = model.predict(X_test)
import joblib # Add this import at the top of your script

# --- 7. Save the Trained Model ---
# Define the path where you want to save the model.
# Ensure the 'models' directory exists in your project structure.
model_save_path = 'models/logistic_regression_spam_detector.joblib'
tfidf_vectorizer_save_path = 'models/tfidf_vectorizer.joblib'

print(f"\nSaving trained model to {model_save_path}...")
joblib.dump(model, model_save_path)
print("Model saved successfully.")

print(f"Saving TF-IDF Vectorizer to {tfidf_vectorizer_save_path}...")
joblib.dump(tfidf_vectorizer, tfidf_vectorizer_save_path)
print("TF-IDF Vectorizer saved successfully.")

# Calculate and print accuracy

accuracy = accuracy_score(y_test, y_pred)
print(f"Accuracy: {accuracy:.4f}")

# Print a detailed classification report
# This includes Precision, Recall, and F1-score for both 'ham' and 'spam' classes.
# Precision: Of all messages predicted as spam/ham, how many were actually spam/ham?
# Recall: Of all actual spam/ham messages, how many did the model correctly identify?
# F1-score: The harmonic mean of precision and recall.
print("\nClassification Report:")
print(classification_report(y_test, y_pred, target_names=['Ham', 'Spam']))

# --- Example Prediction (Optional) ---
def predict_sms_type(sms_text):
    """
    Predicts whether a new SMS message is 'ham' or 'spam'.
    """
    # Preprocess the new SMS text
    processed_sms = preprocess_text(sms_text)
    # Transform the processed SMS using the *same* TF-IDF vectorizer fitted on training data
    sms_vector = tfidf_vectorizer.transform([processed_sms])
    # Make the prediction
    proba = model.predict_proba(sms_vector)[0][1]  # Probability it's spam
    prediction = 1 if proba >= 0.7 else 0  # Set threshold (e.g., 0.7)

    # Return 'Spam' or 'Ham' based on the numerical prediction
    return "Spam" if prediction == 1 else "Ham"

print("\n--- Testing with new messages ---")
test_message_1 = "Congratulations! You've won a FREE iPhone! Click here to claim."
print(f"'{test_message_1}' is predicted as: {predict_sms_type(test_message_1)}")

test_message_2 = "Hey, just checking in. How are you doing today?"
print(f"'{test_message_2}' is predicted as: {predict_sms_type(test_message_2)}")

test_message_3 = "Urgent! Your account has been compromised. Verify your details now: bit.ly/scam"
print(f"'{test_message_3}' is predicted as: {predict_sms_type(test_message_3)}")

test_message_4 = "Can we meet for coffee tomorrow at 10 AM?"
print(f"'{test_message_4}' is predicted as: {predict_sms_type(test_message_4)}")
