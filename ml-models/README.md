# FocusMind - ML Model Training Scripts

This directory contains Python scripts for training the machine learning models used in FocusMind.

## Models

### 1. Isolation Forest (Anomaly Detection)
- **Purpose**: Detect unusual study patterns (frequent switching, short bursts)
- **Input Features**: app_switch_rate, avg_session_duration, distraction_frequency
- **Output**: Anomaly score (0-1)

### 2. LSTM with Attention (Focus Prediction)
- **Purpose**: Predict focus trends based on historical data
- **Input**: Time-series of focus metrics (14-day window)
- **Output**: Next-day focus prediction (0-100)

## Setup

```bash
pip install -r requirements.txt
```

## Training

### Generate Synthetic Data
```bash
python generate_synthetic_data.py
```

### Train Isolation Forest
```bash
cd isolation_forest
python train_isolation_forest.py
```

### Train LSTM with Attention
```bash
cd lstm_attention
python train_lstm_attention.py
```

## Model Conversion

After training, models are automatically converted to TensorFlow Lite format and saved to `../assets/models/`.

## Note

The initial models are trained on synthetic data. For production use, retrain with real anonymized user data collected over time.
