"""
Generate synthetic study session data for training ML models
"""
import numpy as np
import pandas as pd
from datetime import datetime, timedelta
import random

def generate_synthetic_data(num_sessions=1000):
    """Generate synthetic study session data"""
    
    data = []
    start_date = datetime.now() - timedelta(days=90)
    
    for i in range(num_sessions):
        # Random session characteristics
        session_date = start_date + timedelta(days=random.randint(0, 90))
        
        # Study duration (minutes) - normal distribution around 50 minutes
        duration = max(10, int(np.random.normal(50, 15)))
        
        # App switches - more switches = lower focus
        # Good sessions: 0-5 switches, Poor sessions: 10-30 switches
        if random.random() < 0.7:  # 70% good sessions
            app_switches = random.randint(0, 5)
            distractions = random.randint(0, 2)
        else:  # 30% poor sessions
            app_switches = random.randint(10, 30)
            distractions = random.randint(3, 10)
        
        # Calculate app switch rate (per minute)
        app_switch_rate = app_switches / duration if duration > 0 else 0
        
        # Distraction frequency
        distraction_freq = distractions / duration if duration > 0 else 0
        
        # Focus score calculation (simplified)
        duration_score = min(100, (duration / 50) * 100)
        switch_penalty = min(50, app_switch_rate * 50)
        distraction_penalty = min(30, distraction_freq * 100)
        
        focus_score = max(0, duration_score - switch_penalty - distraction_penalty)
        
        # Anomaly flag (1 if anomalous, 0 if normal)
        is_anomaly = 1 if (app_switch_rate > 0.5 or distraction_freq > 0.2) else 0
        
        data.append({
            'session_id': i,
            'date': session_date.strftime('%Y-%m-%d'),
            'duration_minutes': duration,
            'app_switches': app_switches,
            'app_switch_rate': app_switch_rate,
            'distractions': distractions,
            'distraction_frequency': distraction_freq,
            'focus_score': focus_score,
            'is_anomaly': is_anomaly
        })
    
    df = pd.DataFrame(data)
    
    # Save to CSV
    df.to_csv('synthetic_study_data.csv', index=False)
    print(f"Generated {num_sessions} synthetic study sessions")
    print(f"Anomalies: {df['is_anomaly'].sum()} ({df['is_anomaly'].mean()*100:.1f}%)")
    print(f"Average focus score: {df['focus_score'].mean():.1f}")
    
    return df

def generate_time_series_data(num_days=90):
    """Generate time-series data for LSTM training"""
    
    data = []
    start_date = datetime.now() - timedelta(days=num_days)
    
    # Simulate a trend with some noise
    base_focus = 60
    trend = 0.1  # Slight upward trend
    
    for day in range(num_days):
        current_date = start_date + timedelta(days=day)
        
        # Add trend and random noise
        daily_focus = base_focus + (day * trend) + np.random.normal(0, 10)
        daily_focus = max(0, min(100, daily_focus))  # Clamp to 0-100
        
        # Number of sessions per day
        num_sessions = random.randint(1, 5)
        
        # Total study time
        total_minutes = random.randint(30, 300)
        
        data.append({
            'date': current_date.strftime('%Y-%m-%d'),
            'focus_index': daily_focus,
            'session_count': num_sessions,
            'total_study_minutes': total_minutes,
            'day_of_week': current_date.weekday(),
        })
    
    df = pd.DataFrame(data)
    df.to_csv('time_series_data.csv', index=False)
    print(f"Generated {num_days} days of time-series data")
    
    return df

if __name__ == '__main__':
    print("Generating synthetic data for ML model training...")
    
    # Generate session-level data for Isolation Forest
    session_data = generate_synthetic_data(num_sessions=1000)
    
    # Generate time-series data for LSTM
    time_series_data = generate_time_series_data(num_days=90)
    
    print("\nData generation complete!")
    print("Files created:")
    print("- synthetic_study_data.csv")
    print("- time_series_data.csv")
