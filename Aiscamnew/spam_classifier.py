import pandas as pd
from datetime import datetime, timedelta

SPAM_KEYWORDS = ['win', 'lottery', 'cash', 'free', 'urgent', 'claim', 'offer', 'prize', 'congratulations']

def classify_number_as_spam(number: str, reports_df: pd.DataFrame) -> bool:
    number_reports = reports_df[reports_df['number'] == number]
    if number_reports.empty:
        return False

    number_reports['timestamp'] = pd.to_datetime(number_reports['timestamp'], errors='coerce')
    spam_count = number_reports[number_reports['is_spam'] == True].shape[0]
    ham_count = number_reports[number_reports['is_spam'] == False].shape[0]

    # Rule 1: 10 or more spam reports
    if spam_count >= 10:
        return True

    # Rule 2: 5+ spam reports in last 7 days
    recent_cutoff = datetime.now() - timedelta(days=7)
    recent_spam = number_reports[(number_reports['is_spam'] == True) &
                                 (number_reports['timestamp'] >= recent_cutoff)]
    if recent_spam.shape[0] >= 5:
        return True

    # Rule 3: Keyword match with at least 5 spam reports
    if spam_count >= 5:
        for msg in number_reports['message'].dropna().str.lower():
            if any(word in msg for word in SPAM_KEYWORDS):
                return True

    # Rule 4: More spam than ham + keyword
    if spam_count > ham_count:
        for msg in number_reports['message'].dropna().str.lower():
            if any(word in msg for word in SPAM_KEYWORDS):
                return True

    return False
