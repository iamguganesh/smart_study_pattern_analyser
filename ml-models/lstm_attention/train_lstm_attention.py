import pandas as pd
import numpy as np
import tensorflow as tf
from tensorflow import keras
from tensorflow.keras import layers
import os

class AttentionLayer(layers.Layer):
    def __init__(self, **kwargs):
        super(AttentionLayer, self).__init__(**kwargs)

    def build(self, input_shape):
        self.W = self.add_weight(name='attention_weight', 
                                 shape=(input_shape[-1], 1), 
                                 initializer='random_normal', 
                                 trainable=True)
        self.b = self.add_weight(name='attention_bias', 
                                 shape=(input_shape[1], 1), 
                                 initializer='zeros', 
                                 trainable=True)
        super(AttentionLayer, self).build(input_shape)

    def call(self, x):
        e = tf.tanh(tf.matmul(x, self.W) + self.b)
        a = tf.nn.softmax(e, axis=1)
        output = x * a
        return tf.reduce_sum(output, axis=1)

def train_lstm_attention():
    print("Training LSTM with Attention for Focus Prediction...")
    
    # Load synthetic time-series data
    data_path = 'time_series_data.csv'
    if not os.path.exists(data_path):
        print(f"Error: {data_path} not found. Run generate_synthetic_data.py first.")
        return
        
    df = pd.read_csv(data_path)
    focus_scores = df['focus_index'].values
    
    # Prepare sequences (14-day window)
    window_size = 14
    X, y = [], []
    for i in range(len(focus_scores) - window_size):
        X.append(focus_scores[i:i + window_size])
        y.append(focus_scores[i + window_size])
        
    X = np.array(X).reshape(-1, window_size, 1)
    y = np.array(y)
    
    # Build LSTM model with Attention
    model = keras.Sequential([
        layers.Input(shape=(window_size, 1)),
        layers.LSTM(32, return_sequences=True),
        AttentionLayer(),
        layers.Dense(16, activation='relu'),
        layers.Dense(1)
    ])
    
    model.compile(optimizer='adam', loss='mae')
    
    # Train the model
    model.fit(X, y, epochs=100, batch_size=16, verbose=0)
    
    # Convert to TFLite
    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    # Enable selective ops if needed, but standard LSTM should be fine in recent TFLite
    tflite_model = converter.convert()
    
    # Ensure assets/models directory exists
    os.makedirs('assets/models', exist_ok=True)
    
    # Save the TFLite model
    with open('assets/models/lstm_attention.tflite', 'wb') as f:
        f.write(tflite_model)
        
    print("✅ LSTM Attention model trained and saved to assets/models/lstm_attention.tflite")

if __name__ == "__main__":
    train_lstm_attention()
