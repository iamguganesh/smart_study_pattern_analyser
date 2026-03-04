import pandas as pd
import numpy as np
import tensorflow as tf
from tensorflow import keras
from tensorflow.keras import layers
import os

def train_isolation_forest():
    print("Training Isolation Forest (MLP Proxy) for Anomaly Detection...")
    
    # Load synthetic data
    data_path = 'synthetic_study_data.csv'
    if not os.path.exists(data_path):
        print(f"Error: {data_path} not found. Run generate_synthetic_data.py first.")
        return
        
    df = pd.read_csv(data_path)
    
    # Features for anomaly detection
    features = ['app_switch_rate', 'distraction_frequency']
    X = df[features].values
    y = df['is_anomaly'].values
    
    # Simple MLP as a proxy for anomaly detection that can be exported to TFLite
    model = keras.Sequential([
        layers.Input(shape=(len(features),)),
        layers.Dense(16, activation='relu'),
        layers.Dense(8, activation='relu'),
        layers.Dense(1, activation='sigmoid')
    ])
    
    model.compile(optimizer='adam', loss='binary_crossentropy', metrics=['accuracy'])
    
    # Train the model
    model.fit(X, y, epochs=50, batch_size=32, verbose=0)
    
    # Convert to TFLite
    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    tflite_model = converter.convert()
    
    # Ensure assets/models directory exists
    os.makedirs('assets/models', exist_ok=True)
    
    # Save the TFLite model
    with open('assets/models/isolation_forest.tflite', 'wb') as f:
        f.write(tflite_model)
        
    print("✅ Isolation Forest model trained and saved to assets/models/isolation_forest.tflite")

if __name__ == "__main__":
    train_isolation_forest()
