# Health Tips ML Model - Complete Implementation

## 1. Flask API Server (health_api.py)


from flask import Flask, request, jsonify
from flask_cors import CORS
import joblib
import pandas as pd
import numpy as np
from datetime import datetime, timedelta
import logging
import os
from transformers import pipeline
import torch

app = Flask(__name__)
CORS(app)

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Load ML models (will be created later)
try:
    health_model = joblib.load('models/health_prediction_model.pkl')
    tip_generator = joblib.load('models/tip_generation_model.pkl')
    logger.info("Models loaded successfully")
except:
    logger.warning("Models not found, will use rule-based approach")
    health_model = None
    tip_generator = None

# Health tips database by language and condition
HEALTH_TIPS = {
    'en': {
        'low_energy': [
            "🔋 Try eating iron-rich foods like spinach and lentils",
            "☕ Limit caffeine intake and drink more water",
            "🌅 Get 15 minutes of morning sunlight daily",
            "🏃‍♂️ Do light cardio exercises for 20 minutes",
            "🍌 Include vitamin B12 rich foods in your diet"
        ],
        'poor_sleep': [
            "😴 Establish a consistent bedtime routine",
            "📱 Avoid screens 1 hour before bedtime",
            "🛏️ Keep your bedroom cool and dark",
            "🍵 Try chamomile tea 30 minutes before bed",
            "🧘‍♂️ Practice deep breathing exercises"
        ],
        'high_stress': [
            "🧘‍♂️ Practice 10 minutes of meditation daily",
            "🚶‍♂️ Take short walks during breaks",
            "📝 Keep a stress journal to identify triggers",
            "🎵 Listen to calming music",
            "💪 Try progressive muscle relaxation"
        ],
        'diabetes': [
            "🍎 Monitor your blood sugar levels regularly",
            "🥗 Follow a balanced diet with low glycemic foods",
            "💊 Take medications as prescribed",
            "🏃‍♂️ Exercise regularly to manage blood sugar",
            "👨‍⚕️ Schedule regular check-ups with your doctor"
        ],
        'hypertension': [
            "🧂 Reduce sodium intake in your diet",
            "🍌 Include potassium-rich foods like bananas",
            "🏃‍♂️ Do moderate exercise for 30 minutes daily",
            "📊 Monitor your blood pressure regularly",
            "😌 Practice stress management techniques"
        ],
        'general': [
            "💧 Drink 8-10 glasses of water daily",
            "🥗 Eat a variety of colorful fruits and vegetables",
            "🏃‍♂️ Exercise for at least 150 minutes per week",
            "😴 Get 7-9 hours of quality sleep",
            "🧘‍♂️ Practice mindfulness and stress management"
        ]
    },
    'hi': {
        'low_energy': [
            "🔋 पालक और दालों जैसे आयरन युक्त खाद्य पदार्थ खाएं",
            "☕ कैफीन कम करें और अधिक पानी पिएं",
            "🌅 रोजाना 15 मिनट सुबह की धूप लें",
            "🏃‍♂️ 20 मिनट हल्का कार्डियो व्यायाम करें",
            "🍌 विटामिन B12 युक्त भोजन शामिल करें"
        ],
        'poor_sleep': [
            "😴 नियमित सोने का समय बनाएं",
            "📱 सोने से 1 घंटे पहले स्क्रीन से बचें",
            "🛏️ अपना कमरा ठंडा और अंधेरा रखें",
            "🍵 सोने से 30 मिनट पहले कैमोमाइल चाय लें",
            "🧘‍♂️ गहरी सांस लेने का अभ्यास करें"
        ],
        'high_stress': [
            "🧘‍♂️ रोजाना 10 मिनट ध्यान करें",
            "🚶‍♂️ ब्रेक के दौरान छोटी सैर करें",
            "📝 तनाव डायरी रखें",
            "🎵 शांत संगीत सुनें",
            "💪 प्रगतिशील मांसपेशी छूट आजमाएं"
        ],
        'diabetes': [
            "🍎 नियमित रूप से ब्लड शुगर चेक करें",
            "🥗 कम ग्लाइसेमिक भोजन लें",
            "💊 दवाइयां समय पर लें",
            "🏃‍♂️ नियमित व्यायाम करें",
            "👨‍⚕️ डॉक्टर से नियमित जांच कराएं"
        ],
        'hypertension': [
            "🧂 नमक का सेवन कम करें",
            "🍌 केले जैसे पोटेशियम युक्त खाद्य पदार्थ लें",
            "🏃‍♂️ रोजाना 30 मिनट मध्यम व्यायाम करें",
            "📊 नियमित रूप से रक्तचाप मापें",
            "😌 तनाव प्रबंधन तकनीकों का अभ्यास करें"
        ],
        'general': [
            "💧 रोजाना 8-10 गिलास पानी पिएं",
            "🥗 रंग-बिरंगे फल और सब्जियां खाएं",
            "🏃‍♂️ सप्ताह में कम से कम 150 मिनट व्यायाम करें",
            "😴 7-9 घंटे की गुणवत्तापूर्ण नींद लें",
            "🧘‍♂️ माइंडफुलनेस और तनाव प्रबंधन का अभ्यास करें"
        ]
    },
    'pa': {
        'low_energy': [
            "🔋 ਪਾਲਕ ਅਤੇ ਦਾਲਾਂ ਵਰਗੇ ਆਇਰਨ ਭਰਪੂਰ ਭੋਜਨ ਖਾਓ",
            "☕ ਕੈਫੀਨ ਘੱਟ ਕਰੋ ਅਤੇ ਜ਼ਿਆਦਾ ਪਾਣੀ ਪੀਓ",
            "🌅 ਰੋਜ਼ਾਨਾ 15 ਮਿੰਟ ਸਵੇਰ ਦੀ ਧੁੱਪ ਲਓ",
            "🏃‍♂️ 20 ਮਿੰਟ ਹਲਕੀ ਕਾਰਡੀਓ ਕਸਰਤ ਕਰੋ",
            "🍌 ਵਿਟਾਮਿਨ B12 ਭਰਪੂਰ ਭੋਜਨ ਸ਼ਾਮਲ ਕਰੋ"
        ],
        'poor_sleep': [
            "😴 ਨਿਯਮਤ ਸੌਣ ਦਾ ਸਮਾਂ ਬਣਾਓ",
            "📱 ਸੌਣ ਤੋਂ 1 ਘੰਟਾ ਪਹਿਲਾਂ ਸਕ੍ਰੀਨ ਤੋਂ ਬਚੋ",
            "🛏️ ਆਪਣਾ ਕਮਰਾ ਠੰਡਾ ਅਤੇ ਹਨੇਰਾ ਰੱਖੋ",
            "🍵 ਸੌਣ ਤੋਂ 30 ਮਿੰਟ ਪਹਿਲਾਂ ਕੈਮੋਮਾਈਲ ਚਾਹ ਲਓ",
            "🧘‍♂️ ਡੂੰਘੇ ਸਾਹ ਲੈਣ ਦਾ ਅਭਿਆਸ ਕਰੋ"
        ],
        'high_stress': [
            "🧘‍♂️ ਰੋਜ਼ਾਨਾ 10 ਮਿੰਟ ਧਿਆਨ ਕਰੋ",
            "🚶‍♂️ ਬ੍ਰੇਕ ਦੌਰਾਨ ਛੋਟੀ ਸੈਰ ਕਰੋ",
            "📝 ਤਣਾਅ ਡਾਇਰੀ ਰੱਖੋ",
            "🎵 ਸ਼ਾਂਤ ਸੰਗੀਤ ਸੁਣੋ",
            "💪 ਪ੍ਰਗਤੀਸ਼ੀਲ ਮਾਸਪੇਸ਼ੀ ਛੋਟ ਕਰੋ"
        ],
        'diabetes': [
            "🍎 ਨਿਯਮਤ ਰੂਪ ਵਿੱਚ ਬਲੱਡ ਸ਼ੂਗਰ ਚੈੱਕ ਕਰੋ",
            "🥗 ਘੱਟ ਗਲਾਈਸੇਮਿਕ ਭੋਜਨ ਲਓ",
            "💊 ਦਵਾਈਆਂ ਸਮੇਂ ਸਿਰ ਲਓ",
            "🏃‍♂️ ਨਿਯਮਤ ਕਸਰਤ ਕਰੋ",
            "👨‍⚕️ ਡਾਕਟਰ ਨਾਲ ਨਿਯਮਤ ਜਾਂਚ ਕਰਾਓ"
        ],
        'hypertension': [
            "🧂 ਲੂਣ ਦਾ ਸੇਵਨ ਘੱਟ ਕਰੋ",
            "🍌 ਕੇਲੇ ਵਰਗੇ ਪੋਟਾਸ਼ੀਅਮ ਭਰਪੂਰ ਭੋਜਨ ਲਓ",
            "🏃‍♂️ ਰੋਜ਼ਾਨਾ 30 ਮਿੰਟ ਦਰਮਿਆਨੀ ਕਸਰਤ ਕਰੋ",
            "📊 ਨਿਯਮਤ ਰੂਪ ਵਿੱਚ ਬਲੱਡ ਪ੍ਰੈਸ਼ਰ ਮਾਪੋ",
            "😌 ਤਣਾਅ ਪ੍ਰਬੰਧਨ ਤਕਨੀਕਾਂ ਦਾ ਅਭਿਆਸ ਕਰੋ"
        ],
        'general': [
            "💧 ਰੋਜ਼ਾਨਾ 8-10 ਗਲਾਸ ਪਾਣੀ ਪੀਓ",
            "🥗 ਰੰਗ-ਬਿਰੰਗੇ ਫਲ ਅਤੇ ਸਬਜ਼ੀਆਂ ਖਾਓ",
            "🏃‍♂️ ਹਫਤੇ ਵਿੱਚ ਘੱਟੋ ਘੱਟ 150 ਮਿੰਟ ਕਸਰਤ ਕਰੋ",
            "😴 7-9 ਘੰਟੇ ਦੀ ਗੁਣਵੱਤਾ ਭਰਪੂਰ ਨੀਂਦ ਲਓ",
            "🧘‍♂️ ਮਾਈਂਡਫੁਲਨੈਸ ਅਤੇ ਤਣਾਅ ਪ੍ਰਬੰਧਨ ਦਾ ਅਭਿਆਸ ਕਰੋ"
        ]
    }
}

def analyze_health_data(answers, conditions, symptoms):
    """Analyze health data and determine focus areas"""
    focus_areas = []
    
    # Analyze scale answers
    for answer in answers:
        if answer.get('type') == 'scale' and answer.get('score'):
            score = answer['score']
            question_index = answer['question_index']
            
            if question_index == 0 and score <= 2:  # Energy level
                focus_areas.append('low_energy')
            elif question_index == 1 and score <= 2:  # Sleep
                focus_areas.append('poor_sleep')
            elif question_index == 3 and score <= 2:  # Stress
                focus_areas.append('high_stress')
    
    # Add condition-specific focus areas
    if 'Diabetes' in conditions:
        focus_areas.append('diabetes')
    if 'Hypertension' in conditions:
        focus_areas.append('hypertension')
    
    return focus_areas if focus_areas else ['general']

def get_personalized_tips(focus_areas, language='en', limit=5):
    """Generate personalized health tips based on focus areas"""
    tips = []
    tips_db = HEALTH_TIPS.get(language, HEALTH_TIPS['en'])
    
    for area in focus_areas:
        if area in tips_db:
            tips.extend(tips_db[area][:2])  # Take 2 tips per area
    
    # Fill remaining with general tips
    if len(tips) < limit:
        general_tips = tips_db.get('general', [])
        tips.extend(general_tips[:limit - len(tips)])
    
    return tips[:limit]

@app.route('/health_tips', methods=['POST'])
def generate_health_tips():
    try:
        data = request.get_json()
        
        # Extract data
        user_id = data.get('user_id')
        health_score = data.get('health_score', 50)
        answers = data.get('answers', [])
        language = data.get('language', 'en')
        conditions = data.get('conditions', [])
        medications = data.get('medications', '')
        symptoms = data.get('symptoms', [])
        
        logger.info(f"Processing health tips for user: {user_id}")
        
        # Analyze health data
        focus_areas = analyze_health_data(answers, conditions, symptoms)
        
        # Generate personalized tips
        tips = get_personalized_tips(focus_areas, language)
        
        # Add medication reminders if applicable
        if medications and medications.strip():
            med_reminder = {
                'en': "💊 Remember to take your medications as prescribed",
                'hi': "💊 अपनी दवाइयां निर्धारित अनुसार लेना याद रखें",
                'pa': "💊 ਆਪਣੀਆਂ ਦਵਾਈਆਂ ਨਿਰਧਾਰਿਤ ਅਨੁਸਾਰ ਲੈਣਾ ਯਾਦ ਰੱਖੋ"
            }
            tips.insert(0, med_reminder.get(language, med_reminder['en']))
        
        # Add symptom-specific advice
        if symptoms and len(symptoms) > 0:
            symptom_advice = {
                'en': "🩺 Monitor your symptoms and consult a doctor if they persist",
                'hi': "🩺 अपने लक्षणों पर नज़र रखें और यदि ये बने रहें तो डॉक्टर से सलाह लें",
                'pa': "🩺 ਆਪਣੇ ਲੱਛਣਾਂ ਦੀ ਨਿਗਰਾਨੀ ਕਰੋ ਅਤੇ ਜੇ ਇਹ ਜਾਰੀ ਰਹਿਣ ਤਾਂ ਡਾਕਟਰ ਨਾਲ ਸਲਾਹ ਕਰੋ"
            }
            tips.append(symptom_advice.get(language, symptom_advice['en']))
        
        return jsonify({
            'success': True,
            'tips': tips,
            'focus_areas': focus_areas,
            'health_score': health_score,
            'recommendations': len(tips)
        })
        
    except Exception as e:
        logger.error(f"Error generating health tips: {str(e)}")
        return jsonify({
            'success': False,
            'error': str(e),
            'tips': get_personalized_tips(['general'], language)
        }), 500

@app.route('/health_prediction', methods=['POST'])
def predict_health_risk():
    try:
        data = request.get_json()
        
        # Extract features for prediction
        answers = data.get('answers', [])
        conditions = data.get('conditions', [])
        age = data.get('age', 30)  # Default age if not provided
        
        # Create feature vector
        features = []
        for answer in answers:
            if answer.get('type') == 'scale':
                features.append(answer.get('score', 3))
        
        # Pad features to fixed length
        while len(features) < 7:
            features.append(3)
        
        # Add condition flags
        condition_flags = [
            1 if 'Diabetes' in conditions else 0,
            1 if 'Hypertension' in conditions else 0,
            1 if 'Heart Disease' in conditions else 0,
            1 if 'Asthma' in conditions else 0,
        ]
        
        features.extend(condition_flags)
        features.append(age)
        
        # Simple risk calculation (can be replaced with ML model)
        avg_score = sum(features[:7]) / 7
        condition_risk = sum(condition_flags) * 0.2
        
        risk_score = max(0, min(1, (5 - avg_score) / 4 + condition_risk))
        
        risk_level = 'Low'
        if risk_score > 0.7:
            risk_level = 'High'
        elif risk_score > 0.4:
            risk_level = 'Medium'
        
        return jsonify({
            'success': True,
            'risk_score': round(risk_score * 100),
            'risk_level': risk_level,
            'features': features
        })
        
    except Exception as e:
        logger.error(f"Error in health prediction: {str(e)}")
        return jsonify({
            'success': False,
            'error': str(e),
            'risk_score': 50,
            'risk_level': 'Medium'
        }), 500

@app.route('/health_history', methods=['POST'])
def get_health_history():
    try:
        data = request.get_json()
        user_id = data.get('user_id')
        days = data.get('days', 30)
        
        # This would typically fetch from database
        # For now, return mock data
        history = []
        for i in range(days):
            date = datetime.now() - timedelta(days=i)
            history.append({
                'date': date.strftime('%Y-%m-%d'),
                'health_score': 60 + (i % 30),
                'mood': 'Good' if i % 3 == 0 else 'Fair',
                'exercise': i % 2 == 0,
                'symptoms': [] if i % 5 != 0 else ['Headache']
            })
        
        return jsonify({
            'success': True,
            'history': history,
            'user_id': user_id
        })
        
    except Exception as e:
        logger.error(f"Error getting health history: {str(e)}")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

if __name__ == '__main__':
    # Create models directory if it doesn't exist
    os.makedirs('models', exist_ok=True)
    
    app.run(debug=True, host='0.0.0.0', port=8000)


## 2. ML Model Training Script (train_model.py)


import pandas as pd
import numpy as np
from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestClassifier, RandomForestRegressor
from sklearn.preprocessing import StandardScaler, LabelEncoder
from sklearn.metrics import classification_report, mean_squared_error
import joblib
import os

# Create synthetic health data for training
def create_health_dataset(n_samples=10000):
    np.random.seed(42)
    
    # Generate synthetic health survey data
    data = []
    
    for i in range(n_samples):
        # Basic demographics
        age = np.random.normal(35, 12)
        age = max(18, min(80, age))
        
        # Health metrics (1-5 scale)
        energy_level = np.random.randint(1, 6)
        sleep_hours = np.random.choice([1, 2, 3, 5, 4], p=[0.1, 0.2, 0.3, 0.3, 0.1])
        exercise_freq = np.random.randint(1, 6)
        stress_level = np.random.randint(1, 6)
        nutrition_score = np.random.randint(1, 6)
        mental_wellbeing = np.random.randint(1, 6)
        water_intake = np.random.randint(1, 6)
        
        # Health conditions (binary)
        has_diabetes = np.random.choice([0, 1], p=[0.9, 0.1])
        has_hypertension = np.random.choice([0, 1], p=[0.85, 0.15])
        has_heart_disease = np.random.choice([0, 1], p=[0.95, 0.05])
        has_asthma = np.random.choice([0, 1], p=[0.92, 0.08])
        
        # Calculate health score (target variable)
        base_score = (energy_level + sleep_hours + exercise_freq + 
                     (6 - stress_level) + nutrition_score + 
                     mental_wellbeing + water_intake) / 7 * 20
        
        # Adjust for conditions
        if has_diabetes:
            base_score -= 10
        if has_hypertension:
            base_score -= 8
        if has_heart_disease:
            base_score -= 15
        if has_asthma:
            base_score -= 5
        
        health_score = max(0, min(100, base_score + np.random.normal(0, 5)))
        
        # Risk level based on health score
        if health_score >= 80:
            risk_level = 'Low'
        elif health_score >= 60:
            risk_level = 'Medium'
        else:
            risk_level = 'High'
        
        data.append([
            age, energy_level, sleep_hours, exercise_freq, stress_level,
            nutrition_score, mental_wellbeing, water_intake,
            has_diabetes, has_hypertension, has_heart_disease, has_asthma,
            health_score, risk_level
        ])
    
    columns = [
        'age', 'energy_level', 'sleep_hours', 'exercise_freq', 'stress_level',
        'nutrition_score', 'mental_wellbeing', 'water_intake',
        'has_diabetes', 'has_hypertension', 'has_heart_disease', 'has_asthma',
        'health_score', 'risk_level'
    ]
    
    return pd.DataFrame(data, columns=columns)

# Train health prediction models
def train_health_models():
    print("Creating synthetic health dataset...")
    df = create_health_dataset(10000)
    
    # Features and targets
    feature_columns = [
        'age', 'energy_level', 'sleep_hours', 'exercise_freq', 'stress_level',
        'nutrition_score', 'mental_wellbeing', 'water_intake',
        'has_diabetes', 'has_hypertension', 'has_heart_disease', 'has_asthma'
    ]
    
    X = df[feature_columns]
    y_score = df['health_score']
    y_risk = df['risk_level']
    
    # Split data
    X_train, X_test, y_score_train, y_score_test, y_risk_train, y_risk_test = train_test_split(
        X, y_score, y_risk, test_size=0.2, random_state=42
    )
    
    # Scale features
    scaler = StandardScaler()
    X_train_scaled = scaler.fit_transform(X_train)
    X_test_scaled = scaler.transform(X_test)
    
    # Train health score regression model
    print("Training health score regression model...")
    score_model = RandomForestRegressor(n_estimators=100, random_state=42)
    score_model.fit(X_train_scaled, y_score_train)
    
    score_pred = score_model.predict(X_test_scaled)
    score_mse = mean_squared_error(y_score_test, score_pred)
    print(f"Health Score MSE: {score_mse:.2f}")
    
    # Train risk level classification model
    print("Training risk level classification model...")
    le = LabelEncoder()
    y_risk_train_encoded = le.fit_transform(y_risk_train)
    y_risk_test_encoded = le.transform(y_risk_test)
    
    risk_model = RandomForestClassifier(n_estimators=100, random_state=42)
    risk_model.fit(X_train_scaled, y_risk_train_encoded)
    
    risk_pred = risk_model.predict(X_test_scaled)
    print("Risk Level Classification Report:")
    print(classification_report(y_risk_test_encoded, risk_pred, target_names=le.classes_))
    
    # Save models
    os.makedirs('models', exist_ok=True)
    
    joblib.dump(score_model, 'models/health_score_model.pkl')
    joblib.dump(risk_model, 'models/risk_model.pkl')
    joblib.dump(scaler, 'models/scaler.pkl')
    joblib.dump(le, 'models/label_encoder.pkl')
    
    # Create a combined model for easier use
    combined_model = {
        'score_model': score_model,
        'risk_model': risk_model,
        'scaler': scaler,
        'label_encoder': le,
        'feature_columns': feature_columns
    }
    
    joblib.dump(combined_model, 'models/health_prediction_model.pkl')
    
    print("Models saved successfully!")
    
    return combined_model

if __name__ == "__main__":
    train_health_models()


## 3. Enhanced Flask API with ML Integration (enhanced_health_api.py)


from flask import Flask, request, jsonify
from flask_cors import CORS
import joblib
import pandas as pd
import numpy as np
from datetime import datetime, timedelta
import logging
import os

app = Flask(__name__)
CORS(app)

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Load trained models
try:
    models = joblib.load('models/health_prediction_model.pkl')
    logger.info("ML models loaded successfully")
    ML_ENABLED = True
except:
    logger.warning("ML models not found, using rule-based approach")
    ML_ENABLED = False

# ... (Include all the HEALTH_TIPS from the first file) ...

def predict_with_ml(answers, conditions, age=30):
    """Use ML model for health prediction"""
    if not ML_ENABLED:
        return None
    
    try:
        # Prepare features
        features = []
        
        # Add age
        features.append(age)
        
        # Add scale answers (pad if necessary)
        scale_answers = []
        for answer in answers:
            if answer.get('type') == 'scale':
                scale_answers.append(answer.get('score', 3))
        
        while len(scale_answers) < 7:
            scale_answers.append(3)
        
        features.extend(scale_answers[:7])
        
        # Add condition flags
        condition_flags = [
            1 if 'Diabetes' in conditions else 0,
            1 if 'Hypertension' in conditions else 0,
            1 if 'Heart Disease' in conditions else 0,
            1 if 'Asthma' in conditions else 0,
        ]
        
        features.extend(condition_flags)
        
        # Reshape for prediction
        features_array = np.array(features).reshape(1, -1)
        features_scaled = models['scaler'].transform(features_array)
        
        # Predict health score and risk
        health_score = models['score_model'].predict(features_scaled)[0]
        risk_encoded = models['risk_model'].predict(features_scaled)[0]
        risk_level = models['label_encoder'].inverse_transform([risk_encoded])[0]
        
        return {
            'health_score': max(0, min(100, int(health_score))),
            'risk_level': risk_level,
            'ml_prediction': True
        }
        
    except Exception as e:
        logger.error(f"ML prediction error: {e}")
        return None

@app.route('/health_tips_ml', methods=['POST'])
def generate_ml_health_tips():
    """Enhanced health tips with ML predictions"""
    try:
        data = request.get_json()
        
        # Extract data
        user_id = data.get('user_id')
        answers = data.get('answers', [])
        language = data.get('language', 'en')
        conditions = data.get('conditions', [])
        age = data.get('age', 30)
        medications = data.get('medications', '')
        symptoms = data.get('symptoms', [])
        
        logger.info(f"Processing ML health tips for user: {user_id}")
        
        # Get ML prediction
        ml_result = predict_with_ml(answers, conditions, age)
        
        if ml_result:
            health_score = ml_result['health_score']
            risk_level = ml_result['risk_level']
        else:
            # Fallback to rule-based calculation
            total_score = 0
            count = 0
            for answer in answers:
                if answer.get('type') == 'scale':
                    total_score += answer.get('score', 3)
                    count += 1
            
            health_score = int((total_score / max(count, 1)) * 20)
            risk_level = 'Medium'
        
        # Analyze for focus areas
        focus_areas = analyze_health_data(answers, conditions, symptoms)
        
        # Generate personalized tips
        tips = get_personalized_tips(focus_areas, language)
        
        # Add ML-enhanced recommendations
        if ml_result and risk_level == 'High':
            urgent_advice = {
                'en': "⚠️ Consider consulting with a healthcare professional soon",
                'hi': "⚠️ जल्दी किसी स्वास्थ्य सेवा पेशेवर से सलाह लेने पर विचार करें",
                'pa': "⚠️ ਜਲਦੀ ਕਿਸੇ ਸਿਹਤ ਸੇਵਾ ਪੇਸ਼ੇਵਰ ਨਾਲ ਸਲਾਹ ਲੈਣ ਬਾਰੇ ਸੋਚੋ"
            }
            tips.insert(0, urgent_advice.get(language, urgent_advice['en']))
        
        return jsonify({
            'success': True,
            'tips': tips,
            'health_score': health_score,
            'risk_level': risk_level,
            'focus_areas': focus_areas,
            'ml_enhanced': ml_result is not None,
            'recommendations': len(tips)
        })
        
    except Exception as e:
        logger.error(f"Error in ML health tips: {str(e)}")
        return jsonify({
            'success': False,
            'error': str(e),
            'tips': get_personalized_tips(['general'], language)
        }), 500

if __name__ == '__main__':
    app.run(debug=True, host='0.0.0.0', port=8000)


