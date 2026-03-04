"""Initial migration - Create all tables

Revision ID: 001
Revises: 
Create Date: 2026-02-12

"""
from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = '001'
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    # Create users table
    op.create_table(
        'users',
        sa.Column('id', sa.String(36), primary_key=True),
        sa.Column('email', sa.String(255), nullable=False, unique=True),
        sa.Column('hashed_password', sa.String(255), nullable=False),
        sa.Column('created_at', sa.DateTime(), nullable=False),
        sa.Column('updated_at', sa.DateTime(), nullable=False),
    )
    op.create_index('ix_users_email', 'users', ['email'])
    
    # Create study_sessions table
    op.create_table(
        'study_sessions',
        sa.Column('id', sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column('user_id', sa.String(36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('start_time', sa.DateTime(), nullable=False),
        sa.Column('end_time', sa.DateTime(), nullable=True),
        sa.Column('duration_minutes', sa.Integer(), nullable=True),
        sa.Column('planned_duration_minutes', sa.Integer(), nullable=False),
        sa.Column('break_duration_minutes', sa.Integer(), nullable=False),
        sa.Column('status', sa.String(20), nullable=False),
        sa.Column('focus_score', sa.Float(), nullable=True),
        sa.Column('distraction_count', sa.Integer(), default=0),
        sa.Column('app_switch_count', sa.Integer(), default=0),
        sa.Column('created_at', sa.DateTime(), nullable=False),
    )
    op.create_index('ix_study_sessions_user_id', 'study_sessions', ['user_id'])
    op.create_index('ix_study_sessions_start_time', 'study_sessions', ['start_time'])
    
    # Create app_usage_records table
    op.create_table(
        'app_usage_records',
        sa.Column('id', sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column('session_id', sa.Integer(), sa.ForeignKey('study_sessions.id', ondelete='CASCADE'), nullable=False),
        sa.Column('package_name', sa.String(255), nullable=False),
        sa.Column('app_name', sa.String(255), nullable=True),
        sa.Column('category', sa.String(50), nullable=True),
        sa.Column('start_time', sa.DateTime(), nullable=False),
        sa.Column('end_time', sa.DateTime(), nullable=True),
        sa.Column('duration_seconds', sa.Integer(), nullable=True),
        sa.Column('is_distraction', sa.Boolean(), default=False),
    )
    op.create_index('ix_app_usage_records_session_id', 'app_usage_records', ['session_id'])
    
    # Create focus_metrics table
    op.create_table(
        'focus_metrics',
        sa.Column('id', sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column('user_id', sa.String(36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('date', sa.String(10), nullable=False),
        sa.Column('total_study_minutes', sa.Integer(), default=0),
        sa.Column('total_break_minutes', sa.Integer(), default=0),
        sa.Column('focus_index', sa.Float(), default=0.0),
        sa.Column('distraction_count', sa.Integer(), default=0),
        sa.Column('app_switch_count', sa.Integer(), default=0),
        sa.Column('session_count', sa.Integer(), default=0),
        sa.Column('anomaly_score', sa.Float(), nullable=True),
        sa.Column('lstm_prediction', sa.Float(), nullable=True),
        sa.Column('created_at', sa.DateTime(), nullable=False),
    )
    op.create_index('ix_focus_metrics_user_id', 'focus_metrics', ['user_id'])
    op.create_index('ix_focus_metrics_date', 'focus_metrics', ['date'])
    op.create_unique_constraint('uq_user_date', 'focus_metrics', ['user_id', 'date'])
    
    # Create distraction_events table
    op.create_table(
        'distraction_events',
        sa.Column('id', sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column('session_id', sa.Integer(), sa.ForeignKey('study_sessions.id', ondelete='CASCADE'), nullable=False),
        sa.Column('app_name', sa.String(255), nullable=False),
        sa.Column('timestamp', sa.DateTime(), nullable=False),
        sa.Column('duration_seconds', sa.Integer(), default=0),
    )
    op.create_index('ix_distraction_events_session_id', 'distraction_events', ['session_id'])
    op.create_index('ix_distraction_events_timestamp', 'distraction_events', ['timestamp'])
    
    # Create app_classifications table
    op.create_table(
        'app_classifications',
        sa.Column('id', sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column('user_id', sa.String(36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('package_name', sa.String(255), nullable=False),
        sa.Column('app_name', sa.String(255), nullable=True),
        sa.Column('category', sa.String(50), nullable=False),
        sa.Column('is_auto_detected', sa.Boolean(), default=True),
        sa.Column('last_used', sa.DateTime(), nullable=True),
        sa.Column('usage_count', sa.Integer(), default=0),
        sa.Column('created_at', sa.DateTime(), nullable=False),
    )
    op.create_index('ix_app_classifications_user_id', 'app_classifications', ['user_id'])
    op.create_unique_constraint('uq_user_package', 'app_classifications', ['user_id', 'package_name'])


def downgrade() -> None:
    op.drop_table('app_classifications')
    op.drop_table('distraction_events')
    op.drop_table('focus_metrics')
    op.drop_table('app_usage_records')
    op.drop_table('study_sessions')
    op.drop_table('users')
