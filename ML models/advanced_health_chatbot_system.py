# Advanced Health Chatbot System with LLM Integration

## 1. Main Flask API Server (health_chatbot_server.py)


from flask import Flask, request, jsonify
from flask_cors import CORS
import json
import random
import re
from datetime import datetime, timedelta
import sqlite3
import logging
from transformers import pipeline, AutoTokenizer, AutoModelForCausalLM
import torch
import openai
import os
from textblob import TextBlob
import nltk
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity
import numpy as np

app = Flask(__name__)
CORS(app)

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Initialize database
def init_database():
    conn = sqlite3.connect('health_chatbot.db')
    cursor = conn.cursor()
    
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS conversations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id TEXT,
            specialty TEXT,
            user_message TEXT,
            bot_response TEXT,
            language TEXT,
            timestamp DATETIME,
            symptoms TEXT,
            severity_score INTEGER
        )
    ''')
    
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS health_knowledge (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            category TEXT,
            condition TEXT,
            symptoms TEXT,
            remedies TEXT,
            who_guidelines TEXT,
            severity TEXT,
            language TEXT
        )
    ''')
    
    conn.commit()
    conn.close()

# Initialize LLM models
class HealthLLM:
    def __init__(self):
        try:
            # Try to load a medical-focused model
            self.tokenizer = AutoTokenizer.from_pretrained("microsoft/DialoGPT-small")
            self.model = AutoModelForCausalLM.from_pretrained("microsoft/DialoGPT-small")
            self.medical_pipeline = pipeline("text-generation", 
                                            model="microsoft/DialoGPT-small", 
                                            tokenizer=self.tokenizer)
            logger.info("LLM models loaded successfully")
            self.llm_available = True
        except Exception as e:
            logger.warning(f"LLM models not available: {e}")
            self.llm_available = False
    
    def generate_response(self, prompt, max_length=200):
        if not self.llm_available:
            return None
        
        try:
            # Create medical context
            medical_context = f"As a medical AI assistant following WHO guidelines, provide safe and helpful health information. User query: {prompt}"
            
            response = self.medical_pipeline(
                medical_context,
                max_length=max_length,
                num_return_sequences=1,
                temperature=0.7,
                do_sample=True,
                pad_token_id=self.tokenizer.eos_token_id
            )
            
            return response[0]['generated_text'].replace(medical_context, "").strip()
        except Exception as e:
            logger.error(f"LLM generation error: {e}")
            return None

# Initialize components
init_database()
health_llm = HealthLLM()

# WHO Guidelines-based Health Knowledge Database
HEALTH_DATABASE = {
    'symptoms': {
        'fever': {
            'en': {
                'description': 'Body temperature above 38°C (100.4°F)',
                'remedies': [
                    '💧 Drink plenty of fluids (water, herbal teas)',
                    '🛏️ Get adequate rest and sleep',
                    '🌡️ Use cool compresses on forehead',
                    '🥣 Eat light, nutritious foods',
                    '💊 Consider paracetamol if needed (follow dosage)'
                ],
                'who_guidelines': 'WHO recommends monitoring temperature, staying hydrated, and seeking medical care if fever persists beyond 3 days or exceeds 39°C',
                'severity': 'low',
                'warning_signs': 'Seek immediate care if: temperature >39.5°C, difficulty breathing, severe headache, rash'
            },
            'hi': {
                'description': 'शरीर का तापमान 38°C (100.4°F) से अधिक',
                'remedies': [
                    '💧 भरपूर तरल पदार्थ पिएं (पानी, हर्बल चाय)',
                    '🛏️ पर्याप्त आराम और नींद लें',
                    '🌡️ माथे पर ठंडी पट्टी का प्रयोग करें',
                    '🥣 हल्का, पौष्टिक भोजन करें',
                    '💊 आवश्यकता पड़ने पर पेरासिटामोल लें (खुराक का पालन करें)'
                ],
                'who_guidelines': 'WHO के अनुसार तापमान की निगरानी करें, हाइड्रेटेड रहें, और यदि बुखार 3 दिन से अधिक बना रहे या 39°C से अधिक हो तो चिकित्सा सहायता लें',
                'severity': 'low'
            },
            'pa': {
                'description': 'ਸਰੀਰ ਦਾ ਤਾਪਮਾਨ 38°C (100.4°F) ਤੋਂ ਜ਼ਿਆਦਾ',
                'remedies': [
                    '💧 ਭਰਪੂਰ ਤਰਲ ਪਦਾਰਥ ਪੀਓ (ਪਾਣੀ, ਜੜੀ-ਬੂਟੀਆਂ ਵਾਲੀ ਚਾਹ)',
                    '🛏️ ਉਚਿਤ ਆਰਾਮ ਅਤੇ ਨੀਂਦ ਲਓ',
                    '🌡️ ਮੱਥੇ ਉੱਤੇ ਠੰਡੀ ਪੱਟੀ ਦਾ ਪ੍ਰਯੋਗ ਕਰੋ',
                    '🥣 ਹਲਕਾ, ਪੌਸ਼ਟਿਕ ਭੋਜਨ ਖਾਓ',
                    '💊 ਲੋੜ ਪੈਣ ਤੇ ਪੈਰਾਸੀਟਾਮੋਲ ਲਓ (ਖੁਰਾਕ ਦਾ ਪਾਲਣ ਕਰੋ)'
                ],
                'who_guidelines': 'WHO ਦੇ ਅਨੁਸਾਰ ਤਾਪਮਾਨ ਦੀ ਨਿਗਰਾਨੀ ਕਰੋ, ਹਾਈਡ੍ਰੇਟਿਡ ਰਹੋ, ਅਤੇ ਜੇ ਬੁਖਾਰ 3 ਦਿਨਾਂ ਤੋਂ ਜ਼ਿਆਦਾ ਰਹੇ ਜਾਂ 39°C ਤੋਂ ਜ਼ਿਆਦਾ ਹੋਵੇ ਤਾਂ ਡਾਕਟਰੀ ਮਦਦ ਲਓ',
                'severity': 'low'
            }
        },
        'cough': {
            'en': {
                'description': 'Persistent coughing, dry or with phlegm',
                'remedies': [
                    '🍯 Honey with warm water (for adults)',
                    '💨 Steam inhalation with eucalyptus',
                    '🫖 Warm herbal teas (ginger, turmeric)',
                    '🚭 Avoid smoking and pollutants',
                    '💧 Stay well hydrated',
                    '🌿 Tulsi (Holy Basil) leaves with honey'
                ],
                'who_guidelines': 'WHO recommends avoiding cough suppressants for productive cough, seek medical attention if cough persists >3 weeks',
                'severity': 'low',
                'warning_signs': 'Seek care if: blood in cough, high fever, difficulty breathing, chest pain'
            },
            'hi': {
                'description': 'लगातार खांसी, सूखी या कफ के साथ',
                'remedies': [
                    '🍯 गुनगुने पानी के साथ शहद (वयस्कों के लिए)',
                    '💨 नीलगिरी के साथ भाप लेना',
                    '🫖 गर्म हर्बल चाय (अदरक, हल्दी)',
                    '🚭 धूम्रपान और प्रदूषण से बचें',
                    '💧 अच्छी तरह हाइड्रेटेड रहें',
                    '🌿 शहद के साथ तुलसी के पत्ते'
                ],
                'who_guidelines': 'WHO कफ वाली खांसी के लिए खांसी रोकने वाली दवाओं से बचने की सलाह देता है, यदि खांसी 3 सप्ताह से अधिक रहे तो चिकित्सा सहायता लें'
            },
            'pa': {
                'description': 'ਲਗਾਤਾਰ ਖੰਘ, ਸੁੱਕੀ ਜਾਂ ਬਲਗ਼ਮ ਨਾਲ',
                'remedies': [
                    '🍯 ਗਰਮ ਪਾਣੀ ਨਾਲ ਸ਼ਹਿਦ (ਬਾਲਗਾਂ ਲਈ)',
                    '💨 ਨੀਲਗਿਰੀ ਨਾਲ ਭਾਫ਼ ਲੈਣਾ',
                    '🫖 ਗਰਮ ਜੜੀ-ਬੂਟੀਆਂ ਵਾਲੀ ਚਾਹ (ਅਦਰਕ, ਹਲਦੀ)',
                    '🚭 ਸਿਗਰਟਨੋਸ਼ੀ ਅਤੇ ਪ੍ਰਦੂਸ਼ਣ ਤੋਂ ਬਚੋ',
                    '💧 ਚੰਗੀ ਤਰ੍ਹਾਂ ਹਾਈਡ੍ਰੇਟਿਡ ਰਹੋ',
                    '🌿 ਸ਼ਹਿਦ ਨਾਲ ਤੁਲਸੀ ਦੇ ਪੱਤੇ'
                ]
            }
        },
        'headache': {
            'en': {
                'description': 'Pain or discomfort in the head or neck area',
                'remedies': [
                    '💧 Drink plenty of water - dehydration causes headaches',
                    '🛌 Rest in a quiet, dark room',
                    '❄️ Apply cold compress to forehead',
                    '🧘‍♀️ Practice relaxation techniques',
                    '☕ Avoid excessive caffeine',
                    '🌿 Peppermint oil on temples (diluted)'
                ],
                'who_guidelines': 'WHO emphasizes identifying triggers, maintaining regular sleep, and seeking care for sudden severe headaches',
                'severity': 'low'
            },
            'hi': {
                'description': 'सिर या गर्दन के क्षेत्र में दर्द या बेचैनी',
                'remedies': [
                    '💧 भरपूर पानी पिएं - निर्जलीकरण से सिरदर्द होता है',
                    '🛌 शांत, अंधेरे कमरे में आराम करें',
                    '❄️ माथे पर ठंडी पट्टी लगाएं',
                    '🧘‍♀️ विश्राम तकनीकों का अभ्यास करें',
                    '☕ अत्यधिक कैफीन से बचें',
                    '🌿 कनपटी पर पुदीना का तेल (पतला करके)'
                ]
            },
            'pa': {
                'description': 'ਸਿਰ ਜਾਂ ਗਰਦਨ ਦੇ ਖੇਤਰ ਵਿੱਚ ਦਰਦ ਜਾਂ ਬੇਚੈਨੀ',
                'remedies': [
                    '💧 ਭਰਪੂਰ ਪਾਣੀ ਪੀਓ - ਪਾਣੀ ਦੀ ਕਮੀ ਨਾਲ ਸਿਰ ਦਰਦ ਹੁੰਦਾ ਹੈ',
                    '🛌 ਸ਼ਾਂਤ, ਹਨੇਰੇ ਕਮਰੇ ਵਿੱਚ ਆਰਾਮ ਕਰੋ',
                    '❄️ ਮੱਥੇ ਉੱਤੇ ਠੰਡੀ ਪੱਟੀ ਲਗਾਓ',
                    '🧘‍♀️ ਆਰਾਮ ਤਕਨੀਕਾਂ ਦਾ ਅਭਿਆਸ ਕਰੋ',
                    '☕ ਜ਼ਿਆਦਾ ਕੈਫੀਨ ਤੋਂ ਬਚੋ',
                    '🌿 ਕਨਪਟੀ ਉੱਤੇ ਪੁਦੀਨੇ ਦਾ ਤੇਲ (ਪਤਲਾ ਕਰਕੇ)'
                ]
            }
        },
        'stomach_pain': {
            'en': {
                'description': 'Abdominal pain or digestive discomfort',
                'remedies': [
                    '🫖 Ginger tea for nausea and digestion',
                    '🌾 BRAT diet (Bananas, Rice, Applesauce, Toast)',
                    '🔥 Warm compress on abdomen',
                    '💧 Stay hydrated with small sips',
                    '🌿 Fennel seeds or ajwain water',
                    '🥄 Avoid solid foods if nauseous'
                ],
                'who_guidelines': 'WHO recommends oral rehydration for digestive issues, seek care for severe pain, blood, or dehydration signs',
                'severity': 'medium'
            },
            'hi': {
                'description': 'पेट में दर्द या पाचन संबंधी असुविधा',
                'remedies': [
                    '🫖 मतली और पाचन के लिए अदरक की चाय',
                    '🌾 BRAT डाइट (केला, चावल, सेब की चटनी, टोस्ट)',
                    '🔥 पेट पर गर्म सिकाई',
                    '💧 थोड़ा-थोड़ा पानी पीकर हाइड्रेटेड रहें',
                    '🌿 सौंफ या अजवाइन का पानी',
                    '🥄 मतली हो तो ठोस भोजन से बचें'
                ]
            },
            'pa': {
                'description': 'ਪੇਟ ਵਿੱਚ ਦਰਦ ਜਾਂ ਪਾਚਨ ਸੰਬੰਧੀ ਤਕਲੀਫ',
                'remedies': [
                    '🫖 ਮਤਲੀ ਅਤੇ ਪਾਚਨ ਲਈ ਅਦਰਕ ਦੀ ਚਾਹ',
                    '🌾 BRAT ਡਾਈਟ (ਕੇਲਾ, ਚਾਵਲ, ਸੇਬ ਦੀ ਚਟਣੀ, ਟੋਸਟ)',
                    '🔥 ਪੇਟ ਉੱਤੇ ਗਰਮ ਸਿਕਾਈ',
                    '💧 ਥੋੜ੍ਹਾ-ਥੋੜ੍ਹਾ ਪਾਣੀ ਪੀ ਕੇ ਹਾਈਡ੍ਰੇਟਿਡ ਰਹੋ',
                    '🌿 ਸੌਂਫ ਜਾਂ ਅਜਵਾਇਨ ਦਾ ਪਾਣੀ',
                    '🥄 ਮਤਲੀ ਹੋਵੇ ਤਾਂ ਠੋਸ ਭੋਜਨ ਤੋਂ ਬਚੋ'
                ]
            }
        }
    },
    
    'conditions': {
        'diabetes': {
            'en': {
                'description': 'Chronic condition affecting blood sugar levels',
                'remedies': [
                    '🥗 Follow a balanced, low-glycemic diet',
                    '🏃‍♂️ Regular exercise (150 min/week)',
                    '📊 Monitor blood glucose regularly',
                    '💊 Take medications as prescribed',
                    '🦶 Daily foot care and inspection',
                    '👁️ Regular eye examinations'
                ],
                'who_guidelines': 'WHO recommends HbA1c <7%, regular screening, lifestyle modifications, and comprehensive diabetes care',
                'severity': 'high'
            },
            'hi': {
                'description': 'रक्त शर्करा के स्तर को प्रभावित करने वाली पुरानी बीमारी',
                'remedies': [
                    '🥗 संतुलित, कम ग्लाइसेमिक आहार लें',
                    '🏃‍♂️ नियमित व्यायाम (150 मिनट/सप्ताह)',
                    '📊 नियमित रूप से रक्त शर्करा की निगरानी करें',
                    '💊 निर्धारित दवाइयां लें',
                    '🦶 दैनिक पैरों की देखभाल और जांच',
                    '👁️ नियमित आंखों की जांच'
                ]
            },
            'pa': {
                'description': 'ਬਲੱਡ ਸ਼ੂਗਰ ਦੇ ਪੱਧਰ ਨੂੰ ਪ੍ਰਭਾਵਿਤ ਕਰਨ ਵਾਲੀ ਪੁਰਾਣੀ ਬਿਮਾਰੀ',
                'remedies': [
                    '🥗 ਸੰਤੁਲਿਤ, ਘੱਟ ਗਲਾਈਸੇਮਿਕ ਆਹਾਰ ਲਓ',
                    '🏃‍♂️ ਨਿਯਮਤ ਕਸਰਤ (150 ਮਿੰਟ/ਹਫਤਾ)',
                    '📊 ਨਿਯਮਤ ਰੂਪ ਵਿੱਚ ਬਲੱਡ ਸ਼ੂਗਰ ਦੀ ਨਿਗਰਾਨੀ ਕਰੋ',
                    '💊 ਨਿਰਧਾਰਿਤ ਦਵਾਈਆਂ ਲਓ',
                    '🦶 ਰੋਜ਼ਾਨਾ ਪੈਰਾਂ ਦੀ ਦੇਖਭਾਲ ਅਤੇ ਜਾਂਚ',
                    '👁️ ਨਿਯਮਤ ਅੱਖਾਂ ਦੀ ਜਾਂਚ'
                ]
            }
        },
        'hypertension': {
            'en': {
                'description': 'High blood pressure condition',
                'remedies': [
                    '🧂 Reduce sodium intake (<2.3g/day)',
                    '🏃‍♂️ Regular aerobic exercise',
                    '📊 Monitor blood pressure regularly',
                    '🚭 Quit smoking completely',
                    '🍷 Limit alcohol consumption',
                    '🧘‍♀️ Stress management techniques'
                ],
                'who_guidelines': 'WHO target: <140/90 mmHg, lifestyle modifications, medication adherence, regular monitoring',
                'severity': 'high'
            },
            'hi': {
                'description': 'उच्च रक्तचाप की स्थिति',
                'remedies': [
                    '🧂 नमक का सेवन कम करें (<2.3g/दिन)',
                    '🏃‍♂️ नियमित एरोबिक व्यायाम',
                    '📊 नियमित रूप से रक्तचाप की निगरानी करें',
                    '🚭 धूम्रपान पूरी तरह छोड़ें',
                    '🍷 शराब का सेवन सीमित करें',
                    '🧘‍♀️ तनाव प्रबंधन तकनीकें'
                ]
            },
            'pa': {
                'description': 'ਹਾਈ ਬਲੱਡ ਪ੍ਰੈਸ਼ਰ ਦੀ ਸਥਿਤੀ',
                'remedies': [
                    '🧂 ਲੂਣ ਦਾ ਸੇਵਨ ਘੱਟ ਕਰੋ (<2.3g/ਦਿਨ)',
                    '🏃‍♂️ ਨਿਯਮਤ ਐਰੋਬਿਕ ਕਸਰਤ',
                    '📊 ਨਿਯਮਤ ਰੂਪ ਵਿੱਚ ਬਲੱਡ ਪ੍ਰੈਸ਼ਰ ਦੀ ਨਿਗਰਾਨੀ ਕਰੋ',
                    '🚭 ਸਿਗਰਟਨੋਸ਼ੀ ਪੂਰੀ ਤਰ੍ਹਾਂ ਛੱਡੋ',
                    '🍷 ਸ਼ਰਾਬ ਦਾ ਸੇਵਨ ਸੀਮਿਤ ਕਰੋ',
                    '🧘‍♀️ ਤਣਾਅ ਪ੍ਰਬੰਧਨ ਤਕਨੀਕਾਂ'
                ]
            }
        }
    },

    'home_remedies': {
        'immunity_boost': {
            'en': [
                '🍋 Warm lemon water with honey (morning)',
                '🧄 Raw garlic clove daily',
                '🫖 Turmeric milk before bed',
                '🌿 Fresh ginger tea 2-3 times daily',
                '🥬 Include vitamin C rich foods',
                '😴 Adequate sleep (7-8 hours)',
                '🏃‍♀️ Regular moderate exercise'
            ],
            'hi': [
                '🍋 सुबह शहद के साथ गर्म नींबू पानी',
                '🧄 रोजाना कच्चे लहसुन की एक कली',
                '🫖 सोने से पहले हल्दी वाला दूध',
                '🌿 दिन में 2-3 बार ताजी अदरक की चाय',
                '🥬 विटामिन सी युक्त खाद्य पदार्थ शामिल करें',
                '😴 पर्याप्त नींद (7-8 घंटे)',
                '🏃‍♀️ नियमित मध्यम व्यायाम'
            ],
            'pa': [
                '🍋 ਸਵੇਰੇ ਸ਼ਹਿਦ ਨਾਲ ਗਰਮ ਨਿੰਬੂ ਪਾਣੀ',
                '🧄 ਰੋਜ਼ਾਨਾ ਕੱਚੇ ਲਸਣ ਦੀ ਇੱਕ ਕਲੀ',
                '🫖 ਸੌਣ ਤੋਂ ਪਹਿਲਾਂ ਹਲਦੀ ਵਾਲਾ ਦੁੱਧ',
                '🌿 ਦਿਨ ਵਿੱਚ 2-3 ਵਾਰ ਤਾਜ਼ੀ ਅਦਰਕ ਦੀ ਚਾਹ',
                '🥬 ਵਿਟਾਮਿਨ ਸੀ ਭਰਪੂਰ ਖਾਣ ਵਾਲੇ ਪਦਾਰਥ ਸ਼ਾਮਲ ਕਰੋ',
                '😴 ਉਚਿਤ ਨੀਂਦ (7-8 ਘੰਟੇ)',
                '🏃‍♀️ ਨਿਯਮਤ ਮੱਧਮ ਕਸਰਤ'
            ]
        },
        'digestive_health': {
            'en': [
                '🫖 Drink warm water 30 mins before meals',
                '🌿 Jeera (cumin) water on empty stomach',
                '🥄 1 tsp ghee with warm milk at night',
                '🍌 Eat banana with cardamom powder',
                '🥒 Include probiotics (yogurt, buttermilk)',
                '🚶‍♂️ Walk for 10 minutes after meals'
            ],
            'hi': [
                '🫖 भोजन से 30 मिनट पहले गर्म पानी पिएं',
                '🌿 खाली पेट जीरे का पानी',
                '🥄 रात में गर्म दूध के साथ 1 चम्मच घी',
                '🍌 इलायची पाउडर के साथ केला खाएं',
                '🥒 प्रोबायोटिक्स शामिल करें (दही, छाछ)',
                '🚶‍♂️ भोजन के बाद 10 मिनट टहलें'
            ],
            'pa': [
                '🫖 ਖਾਣੇ ਤੋਂ 30 ਮਿੰਟ ਪਹਿਲਾਂ ਗਰਮ ਪਾਣੀ ਪੀਓ',
                '🌿 ਖਾਲੀ ਪੇਟ ਜੀਰੇ ਦਾ ਪਾਣੀ',
                '🥄 ਰਾਤ ਨੂੰ ਗਰਮ ਦੁੱਧ ਨਾਲ 1 ਚੰਮਚ ਘਿਓ',
                '🍌 ਇਲਾਇਚੀ ਪਾਊਡਰ ਨਾਲ ਕੇਲਾ ਖਾਓ',
                '🥒 ਪ੍ਰੋਬਾਇਓਟਿਕਸ ਸ਼ਾਮਲ ਕਰੋ (ਦਹੀਂ, ਮੱਖਣ)',
                '🚶‍♂️ ਖਾਣੇ ਤੋਂ ਬਾਅਦ 10 ਮਿੰਟ ਟਹਿਲੋ'
            ]
        }
    }
}

# Advanced symptom analysis
class SymptomAnalyzer:
    def __init__(self):
        self.severity_keywords = {
            'high': ['severe', 'intense', 'unbearable', 'emergency', 'blood', 'chest pain', 'difficulty breathing'],
            'medium': ['moderate', 'persistent', 'concerning', 'recurring', 'painful'],
            'low': ['mild', 'slight', 'occasional', 'minor', 'light']
        }
        
    def analyze_severity(self, symptoms_text):
        symptoms_text = symptoms_text.lower()
        
        for severity, keywords in self.severity_keywords.items():
            if any(keyword in symptoms_text for keyword in keywords):
                return severity
        
        return 'low'
    
    def extract_symptoms(self, text):
        # Enhanced symptom extraction using NLP
        common_symptoms = ['fever', 'cough', 'headache', 'nausea', 'vomiting', 'diarrhea', 
                          'fatigue', 'weakness', 'pain', 'dizziness', 'shortness of breath']
        
        found_symptoms = []
        text_lower = text.lower()
        
        for symptom in common_symptoms:
            if symptom in text_lower:
                found_symptoms.append(symptom)
        
        return found_symptoms

symptom_analyzer = SymptomAnalyzer()

# Medical knowledge retrieval system
class MedicalKnowledgeRetriever:
    def __init__(self):
        self.vectorizer = TfidfVectorizer(stop_words='english', max_features=1000)
        self._build_knowledge_base()
    
    def _build_knowledge_base(self):
        # Build searchable knowledge base
        self.knowledge_texts = []
        self.knowledge_data = []
        
        for category, items in HEALTH_DATABASE.items():
            for item_name, item_data in items.items():
                if isinstance(item_data, dict):
                    for lang, lang_data in item_data.items():
                        if isinstance(lang_data, dict):
                            text = f"{item_name} {lang_data.get('description', '')} {' '.join(lang_data.get('remedies', []))}"
                            self.knowledge_texts.append(text)
                            self.knowledge_data.append({
                                'category': category,
                                'item': item_name,
                                'language': lang,
                                'data': lang_data
                            })
        
        if self.knowledge_texts:
            self.tfidf_matrix = self.vectorizer.fit_transform(self.knowledge_texts)
    
    def search_knowledge(self, query, language='en', top_k=3):
        if not hasattr(self, 'tfidf_matrix'):
            return []
        
        query_vector = self.vectorizer.transform([query])
        similarities = cosine_similarity(query_vector, self.tfidf_matrix).flatten()
        
        top_indices = similarities.argsort()[-top_k:][::-1]
        
        results = []
        for idx in top_indices:
            if similarities[idx] > 0.1:  # Minimum similarity threshold
                knowledge_item = self.knowledge_data[idx]
                if knowledge_item['language'] == language:
                    results.append(knowledge_item)
        
        return results

knowledge_retriever = MedicalKnowledgeRetriever()

@app.route('/chat/<specialty>', methods=['POST'])
def chat_with_doctor(specialty):
    try:
        data = request.get_json()
        user_message = data.get('message', '')
        language = data.get('language', 'en')
        user_id = data.get('user_id', 'anonymous')
        
        logger.info(f"Chat request: {specialty}, Language: {language}, Message: {user_message}")
        
        # Extract symptoms and analyze severity
        symptoms = symptom_analyzer.extract_symptoms(user_message)
        severity = symptom_analyzer.analyze_severity(user_message)
        
        # Search medical knowledge base
        knowledge_results = knowledge_retriever.search_knowledge(user_message, language)
        
        # Generate response using multiple approaches
        bot_response = _generate_medical_response(user_message, specialty, language, symptoms, knowledge_results, severity)
        
        # Store conversation
        _store_conversation(user_id, specialty, user_message, bot_response, language, symptoms, severity)
        
        return jsonify({
            'reply': bot_response,
            'symptoms_detected': symptoms,
            'severity': severity,
            'specialty': specialty,
            'language': language,
            'knowledge_matches': len(knowledge_results)
        })
        
    except Exception as e:
        logger.error(f"Chat error: {e}")
        return jsonify({
            'reply': _get_error_message(language),
            'error': True
        }), 500

def _generate_medical_response(user_message, specialty, language, symptoms, knowledge_results, severity):
    """Generate comprehensive medical response"""
    
    # Start with knowledge-based response
    response_parts = []
    
    # Add greeting if it's a general greeting
    if any(greeting in user_message.lower() for greeting in ['hi', 'hello', 'hey', 'namaste']):
        greetings = {
            'en': f"Hello! I'm your AI medical assistant specializing in {specialty}. How can I help you today?",
            'hi': f"नमस्ते! मैं {specialty} में विशेषज्ञ आपका AI चिकित्सा सहायक हूं। आज मैं आपकी कैसे सहायता कर सकता हूं?",
            'pa': f"ਸਤ ਸ੍ਰੀ ਅਕਾਲ! ਮੈਂ {specialty} ਵਿੱਚ ਮਾਹਿਰ ਤੁਹਾਡਾ AI ਮੈਡੀਕਲ ਸਹਾਇਕ ਹਾਂ। ਅੱਜ ਮੈਂ ਤੁਹਾਡੀ ਕਿਵੇਂ ਸਹਾਇਤਾ ਕਰ ਸਕਦਾ ਹਾਂ?"
        }
        return greetings.get(language, greetings['en'])
    
    # If symptoms detected, provide specific advice
    if symptoms:
        response_parts.append(_get_symptom_advice(symptoms, language, severity))
    
    # Add knowledge-based information
    if knowledge_results:
        response_parts.append(_format_knowledge_response(knowledge_results, language))
    
    # Add specialty-specific advice
    specialty_advice = _get_specialty_advice(specialty, user_message, language)
    if specialty_advice:
        response_parts.append(specialty_advice)
    
    # Try LLM generation if available
    if health_llm.llm_available:
        llm_response = health_llm.generate_response(f"{specialty} medical query: {user_message}")
        if llm_response and len(llm_response) > 20:
            response_parts.append(f"\n\n🤖 **AI Analysis:** {llm_response}")
    
    # Add safety disclaimer
    safety_disclaimer = _get_safety_disclaimer(language, severity)
    response_parts.append(safety_disclaimer)
    
    # Combine all parts
    final_response = '\n\n'.join(filter(None, response_parts))
    
    return final_response if final_response else _get_default_response(language, specialty)

def _get_symptom_advice(symptoms, language, severity):
    """Get advice for detected symptoms"""
    advice_parts = []
    
    for symptom in symptoms:
        if symptom in HEALTH_DATABASE['symptoms']:
            symptom_data = HEALTH_DATABASE['symptoms'][symptom].get(language, 
                          HEALTH_DATABASE['symptoms'][symptom].get('en', {}))
            
            if symptom_data:
                advice_parts.append(f"**{symptom.title()}:**")
                advice_parts.append(f"📋 {symptom_data.get('description', '')}")
                
                remedies = symptom_data.get('remedies', [])
                if remedies:
                    advice_parts.append("**Remedies:**")
                    advice_parts.extend(remedies)
                
                if 'who_guidelines' in symptom_data:
                    advice_parts.append(f"**WHO Guidelines:** {symptom_data['who_guidelines']}")
    
    return '\n'.join(advice_parts) if advice_parts else ''

def _format_knowledge_response(knowledge_results, language):
    """Format knowledge base search results"""
    if not knowledge_results:
        return ''
    
    response_parts = ["**📚 Medical Information:**"]
    
    for result in knowledge_results[:2]:  # Limit to top 2 results
        data = result['data']
        response_parts.append(f"\n**{result['item'].replace('_', ' ').title()}:**")
        
        if 'description' in data:
            response_parts.append(f"ℹ️ {data['description']}")
        
        if 'remedies' in data:
            response_parts.append("**Recommendations:**")
            response_parts.extend(data['remedies'][:4])  # Limit remedies
    
    return '\n'.join(response_parts)

def _get_specialty_advice(specialty, user_message, language):
    """Get specialty-specific medical advice"""
    specialty_responses = {
        'pediatric': {
            'en': "👶 **Pediatric Care:** Always consult with a pediatrician for children's health issues. Monitor temperature, ensure proper hydration, and watch for concerning symptoms.",
            'hi': "👶 **बाल चिकित्सा देखभाल:** बच्चों के स्वास्थ्य मुद्दों के लिए हमेशा बाल रोग विशेषज्ञ से सलाह लें। तापमान पर नज़र रखें, उचित हाइड्रेशन सुनिश्चित करें।",
            'pa': "👶 **ਬਾਲ ਚਿਕਿਤਸਾ ਦੇਖਭਾਲ:** ਬੱਚਿਆਂ ਦੇ ਸਿਹਤ ਮੁੱਦਿਆਂ ਲਈ ਹਮੇਸ਼ਾ ਬਾਲ ਰੋਗ ਮਾਹਿਰ ਨਾਲ ਸਲਾਹ ਕਰੋ।"
        },
        'geriatric': {
            'en': "👴 **Geriatric Care:** Senior health requires special attention. Monitor medication interactions, ensure regular check-ups, and maintain social connections.",
            'hi': "👴 **वृद्ध देखभाल:** वरिष्ठ स्वास्थ्य पर विशेष ध्यान देने की आवश्यकता है। दवाओं के इंटरेक्शन पर नज़र रखें, नियमित जांच सुनिश्चित करें।",
            'pa': "👴 **ਬੁਜ਼ੁਰਗ ਦੇਖਭਾਲ:** ਬੁਜ਼ੁਰਗਾਂ ਦੀ ਸਿਹਤ ਨੂੰ ਵਿਸ਼ੇਸ਼ ਧਿਆਨ ਦੀ ਲੋੜ ਹੈ।"
        },
        'homeopathy': {
            'en': "🌿 **Homeopathic Approach:** Natural remedies work gradually. Maintain healthy lifestyle, use herbs wisely, and consider constitutional treatment.",
            'hi': "🌿 **होम्योपैथिक दृष्टिकोण:** प्राकृतिक उपचार धीरे-धीरे काम करते हैं। स्वस्थ जीवनशैली बनाए रखें, जड़ी-बूटियों का बुद्धिमानी से उपयोग करें।",
            'pa': "🌿 **ਹੋਮੀਓਪੈਥਿਕ ਪਹੁੰਚ:** ਕੁਦਰਤੀ ਇਲਾਜ ਹੌਲੀ-ਹੌਲੀ ਕੰਮ ਕਰਦੇ ਹਨ।"
        },
        'sexual_health': {
            'en': "❤️ **Sexual Health:** Practice safe sex, regular STI screening, maintain open communication with partners, and don't hesitate to seek professional help.",
            'hi': "❤️ **यौन स्वास्थ्य:** सुरक्षित यौन संबंध का अभ्यास करें, नियमित STI स्क्रीनिंग कराएं, साझेदारों के साथ खुला संवाद बनाए रखें।",
            'pa': "❤️ **ਯੌਨ ਸਿਹਤ:** ਸੁਰੱਖਿਅਤ ਯੌਨ ਸੰਬੰਧਾਂ ਦਾ ਅਭਿਆਸ ਕਰੋ, ਨਿਯਮਤ STI ਸਕ੍ਰੀਨਿੰਗ ਕਰਾਓ।"
        }
    }
    
    return specialty_responses.get(specialty, {}).get(language, '')

def _get_safety_disclaimer(language, severity):
    """Get appropriate safety disclaimer based on severity"""
    disclaimers = {
        'high': {
            'en': "⚠️ **URGENT:** These symptoms may require immediate medical attention. Please consult a healthcare professional or visit emergency services if symptoms worsen.",
            'hi': "⚠️ **तत्काल:** इन लक्षणों के लिए तत्काल चिकित्सा सहायता की आवश्यकता हो सकती है। यदि लक्षण बिगड़ते हैं तो कृपया स्वास्थ्य सेवा पेशेवर से सलाह लें।",
            'pa': "⚠️ **ਤੁਰੰਤ:** ਇਨ੍ਹਾਂ ਲੱਛਣਾਂ ਲਈ ਤੁਰੰਤ ਡਾਕਟਰੀ ਮਦਦ ਦੀ ਲੋੜ ਹੋ ਸਕਦੀ ਹੈ।"
        },
        'medium': {
            'en': "⚕️ **Medical Advice:** Please consult with a healthcare professional for proper diagnosis and treatment. This information is for educational purposes only.",
            'hi': "⚕️ **चिकित्सा सलाह:** उचित निदान और उपचार के लिए कृपया स्वास्थ्य सेवा पेशेवर से सलाह लें। यह जानकारी केवल शैक्षिक उद्देश्यों के लिए है।",
            'pa': "⚕️ **ਮੈਡੀਕਲ ਸਲਾਹ:** ਸਹੀ ਨਿਦਾਨ ਅਤੇ ਇਲਾਜ ਲਈ ਡਾਕਟਰ ਨਾਲ ਸਲਾਹ ਕਰੋ।"
        },
        'low': {
            'en': "ℹ️ **Disclaimer:** This information is for educational purposes only and should not replace professional medical advice. Consult a healthcare provider for personalized care.",
            'hi': "ℹ️ **अस्वीकरण:** यह जानकारी केवल शैक्षिक उद्देश्यों के लिए है और पेशेवर चिकित्सा सलाह का स्थान नहीं ले सकती। व्यक्तिगत देखभाल के लिए स्वास्थ्य सेवा प्रदाता से सलाह लें।",
            'pa': "ℹ️ **ਬੇਦਾਅਵਾ:** ਇਹ ਜਾਣਕਾਰੀ ਸਿਰਫ ਸਿੱਖਿਆ ਦੇ ਮਕਸਦ ਲਈ ਹੈ।"
        }
    }
    
    return disclaimers.get(severity, disclaimers['low']).get(language, disclaimers['low']['en'])

def _get_default_response(language, specialty):
    """Get default response when no specific information is found"""
    defaults = {
        'en': f"I'm here to help with {specialty} related questions. Could you please provide more specific details about your health concern? For example, describe any symptoms, their duration, or what specific advice you're looking for.",
        'hi': f"मैं {specialty} संबंधी प्रश्नों में सहायता के लिए यहां हूं। क्या आप कृपया अपनी स्वास्थ्य संबंधी चिंता के बारे में अधिक विशिष्ट विवरण प्रदान कर सकते हैं?",
        'pa': f"ਮੈਂ {specialty} ਸੰਬੰਧੀ ਸਵਾਲਾਂ ਵਿੱਚ ਮਦਦ ਲਈ ਇੱਥੇ ਹਾਂ। ਕੀ ਤੁਸੀਂ ਆਪਣੀ ਸਿਹਤ ਸੰਬੰਧੀ ਚਿੰਤਾ ਬਾਰੇ ਹੋਰ ਵਿਸਥਾਰ ਦੱਸ ਸਕਦੇ ਹੋ?"
    }
    
    return defaults.get(language, defaults['en'])

def _get_error_message(language):
    """Get error message in appropriate language"""
    errors = {
        'en': "I'm experiencing technical difficulties. Please try again in a moment. If the problem persists, consider consulting a healthcare professional.",
        'hi': "मुझे तकनीकी कठिनाइयों का सामना करना पड़ रहा है। कृपया एक क्षण बाद पुनः प्रयास करें।",
        'pa': "ਮੈਨੂੰ ਤਕਨੀਕੀ ਮੁਸ਼ਕਲਾਂ ਆ ਰਹੀਆਂ ਹਨ। ਕਿਰਪਾ ਕਰਕੇ ਥੋੜ੍ਹੀ ਦੇਰ ਬਾਅਦ ਦੁਬਾਰਾ ਕੋਸ਼ਿਸ਼ ਕਰੋ।"
    }
    
    return errors.get(language, errors['en'])

def _store_conversation(user_id, specialty, user_message, bot_response, language, symptoms, severity):
    """Store conversation in database"""
    try:
        conn = sqlite3.connect('health_chatbot.db')
        cursor = conn.cursor()
        
        cursor.execute('''
            INSERT INTO conversations (user_id, specialty, user_message, bot_response, 
                                    language, timestamp, symptoms, severity_score)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ''', (user_id, specialty, user_message, bot_response, language, 
              datetime.now(), ','.join(symptoms), 
              {'low': 1, 'medium': 2, 'high': 3}.get(severity, 1)))
        
        conn.commit()
        conn.close()
        
    except Exception as e:
        logger.error(f"Database error: {e}")

# Additional endpoints for enhanced functionality

@app.route('/health_tips', methods=['POST'])
def get_health_tips():
    """Get personalized health tips"""
    try:
        data = request.get_json()
        category = data.get('category', 'general')
        language = data.get('language', 'en')
        
        if category in HEALTH_DATABASE['home_remedies']:
            tips = HEALTH_DATABASE['home_remedies'][category].get(language, 
                   HEALTH_DATABASE['home_remedies'][category].get('en', []))
            
            return jsonify({
                'tips': tips,
                'category': category,
                'language': language,
                'success': True
            })
        
        return jsonify({
            'tips': [],
            'message': 'Category not found',
            'success': False
        })
        
    except Exception as e:
        logger.error(f"Health tips error: {e}")
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route('/emergency_check', methods=['POST'])
def emergency_check():
    """Check if symptoms require emergency care"""
    try:
        data = request.get_json()
        symptoms_text = data.get('symptoms', '')
        language = data.get('language', 'en')
        
        # Emergency keywords
        emergency_keywords = [
            'chest pain', 'difficulty breathing', 'severe bleeding', 'unconscious',
            'stroke', 'heart attack', 'severe burns', 'poisoning', 'severe allergic reaction'
        ]
        
        is_emergency = any(keyword in symptoms_text.lower() for keyword in emergency_keywords)
        severity = 'high' if is_emergency else symptom_analyzer.analyze_severity(symptoms_text)
        
        response_messages = {
            'high': {
                'en': "🚨 EMERGENCY: Please call emergency services immediately (911/108) or go to the nearest hospital.",
                'hi': "🚨 आपातकाल: कृपया तुरंत आपातकालीन सेवाओं को कॉल करें (108) या निकटतम अस्पताल जाएं।",
                'pa': "🚨 ਐਮਰਜੈਂਸੀ: ਕਿਰਪਾ ਕਰਕੇ ਤੁਰੰਤ ਐਮਰਜੈਂਸੀ ਸੇਵਾਵਾਂ ਨੂੰ ਕਾਲ ਕਰੋ (108)।"
            },
            'medium': {
                'en': "⚕️ Seek medical attention within 24 hours. Monitor symptoms closely.",
                'hi': "⚕️ 24 घंटे के भीतर चिकित्सा सहायता लें। लक्षणों पर बारीकी से नज़र रखें।",
                'pa': "⚕️ 24 ਘੰਟਿਆਂ ਵਿੱਚ ਡਾਕਟਰੀ ਮਦਦ ਲਓ।"
            },
            'low': {
                'en': "ℹ️ Monitor symptoms. Consider home remedies and consult a doctor if symptoms persist.",
                'hi': "ℹ️ लक्षणों पर नज़र रखें। घरेलू उपचार पर विचार करें और यदि लक्षण बने रहें तो डॉक्टर से सलाह लें।",
                'pa': "ℹ️ ਲੱਛਣਾਂ ਦੀ ਨਿਗਰਾਨੀ ਕਰੋ।"
            }
        }
        
        return jsonify({
            'is_emergency': is_emergency,
            'severity': severity,
            'message': response_messages[severity].get(language, response_messages[severity]['en']),
            'emergency_numbers': {
                'india': '108',
                'us': '911',
                'uk': '999'
            }
        })
        
    except Exception as e:
        logger.error(f"Emergency check error: {e}")
        return jsonify({'error': str(e)}, 500)

@app.route('/conversation_history/<user_id>', methods=['GET'])
def get_conversation_history(user_id):
    """Get user's conversation history"""
    try:
        conn = sqlite3.connect('health_chatbot.db')
        cursor = conn.cursor()
        
        cursor.execute('''
            SELECT specialty, user_message, bot_response, language, timestamp, symptoms
            FROM conversations 
            WHERE user_id = ? 
            ORDER BY timestamp DESC 
            LIMIT 50
        ''', (user_id,))
        
        conversations = []
        for row in cursor.fetchall():
            conversations.append({
                'specialty': row[0],
                'user_message': row[1],
                'bot_response': row[2],
                'language': row[3],
                'timestamp': row[4],
                'symptoms': row[5].split(',') if row[5] else []
            })
        
        conn.close()
        
        return jsonify({
            'conversations': conversations,
            'count': len(conversations),
            'user_id': user_id
        })
        
    except Exception as e:
        logger.error(f"History retrieval error: {e}")
        return jsonify({'error': str(e)}), 500

if __name__ == '__main__':
    logger.info("Starting Advanced Health Chatbot Server...")
    app.run(debug=True, host='0.0.0.0', port=8000)


## 2. Database Setup Script (setup_database.py)


import sqlite3
import json

def setup_advanced_database():
    """Setup comprehensive health database"""
    
    conn = sqlite3.connect('health_chatbot.db')
    cursor = conn.cursor()
    
    # Create enhanced tables
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS medical_conditions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT,
            category TEXT,
            symptoms TEXT,
            treatments TEXT,
            severity TEXT,
            who_guidelines TEXT,
            language TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )
    ''')
    
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS home_remedies (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            condition TEXT,
            remedy TEXT,
            ingredients TEXT,
            instructions TEXT,
            precautions TEXT,
            language TEXT,
            effectiveness_rating INTEGER,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )
    ''')
    
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS user_profiles (
            user_id TEXT PRIMARY KEY,
            age INTEGER,
            gender TEXT,
            medical_conditions TEXT,
            medications TEXT,
            allergies TEXT,
            language_preference TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )
    ''')
    
    # Insert sample medical data
    medical_data = [
        ('Common Cold', 'Respiratory', 'Runny nose, cough, sneezing, mild fever', 
         'Rest, fluids, throat lozenges', 'Low', 
         'WHO recommends symptomatic treatment and rest', 'en'),
        ('सामान्य सर्दी', 'श्वसन', 'बहती नाक, खांसी, छींकना, हल्का बुखार',
         'आराम, तरल पदार्थ, गले की गोलियां', 'Low', 
         'WHO लक्षणात्मक उपचार और आराम की सिफारिश करता है', 'hi'),
    ]
    
    cursor.executemany('''
        INSERT INTO medical_conditions 
        (name, category, symptoms, treatments, severity, who_guidelines, language)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ''', medical_data)
    
    # Insert home remedies
    remedy_data = [
        ('Cold', 'Ginger tea with honey', 'Fresh ginger, honey, hot water',
         'Boil ginger in water for 10 minutes, add honey', 'Do not give honey to infants', 'en', 4),
        ('सर्दी', 'अदरक की चाय शहद के साथ', 'ताजा अदरक, शहद, गर्म पानी',
         'अदरक को 10 मिनट तक उबालें, शहद मिलाएं', 'शिशुओं को शहद न दें', 'hi', 4),
    ]
    
    cursor.executemany('''
        INSERT INTO home_remedies 
        (condition, remedy, ingredients, instructions, precautions, language, effectiveness_rating)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ''', remedy_data)
    
    conn.commit()
    conn.close()
    
    print("Advanced health database setup complete!")

if __name__ == '__main__':
    setup_advanced_database()


