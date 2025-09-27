import pandas as pd
from spam_classifier import classify_number_as_spam

# Load your data
df = pd.read_csv("reports.csv")

# Test with a number
phone_number = "+918888888888"
result = classify_number_as_spam(phone_number, df)

if result:
    print(f"⚠️ {phone_number} is classified as SPAM")
else:
    print(f"✅ {phone_number} is NOT classified as spam")
