# FocusMind Backend API

Backend API for the FocusMind Smart Study Pattern Analyzer application.

## Features

- **Authentication**: JWT-based user authentication
- **Study Sessions**: Track and manage study sessions
- **App Usage**: Record and analyze app usage during study sessions
- **Focus Metrics**: Daily focus metrics and trends
- **Distraction Events**: Track and analyze distractions
- **App Classifications**: Manage app categories (study/distraction/neutral/break)

## Tech Stack

- **Framework**: FastAPI
- **Database**: PostgreSQL
- **ORM**: SQLAlchemy
- **Migrations**: Alembic
- **Authentication**: JWT (python-jose)
- **Password Hashing**: bcrypt (passlib)

## Setup

### Prerequisites

- Python 3.11+
- PostgreSQL 15+
- Docker & Docker Compose (optional, for containerized setup)

### Local Development Setup

1. **Clone the repository** (if not already done)

2. **Create a virtual environment**:
   ```bash
   cd backend
   python -m venv venv
   ```

3. **Activate the virtual environment**:
   - Windows: `venv\Scripts\activate`
   - Linux/Mac: `source venv/bin/activate`

4. **Install dependencies**:
   ```bash
   pip install -r requirements.txt
   ```

5. **Set up environment variables**:
   ```bash
   copy .env.example .env
   ```
   Edit `.env` and update the values, especially:
   - `DATABASE_URL`: Your PostgreSQL connection string
   - `JWT_SECRET_KEY`: A secure random string

6. **Create the database**:
   ```bash
   # Using psql
   psql -U postgres
   CREATE DATABASE focusmind;
   \q
   ```

7. **Run database migrations**:
   ```bash
   alembic upgrade head
   ```

8. **Start the development server**:
   ```bash
   uvicorn app.main:app --reload
   ```

   The API will be available at `http://localhost:8000`

### Docker Setup (Recommended)

1. **Start the services**:
   ```bash
   cd backend
   docker-compose up -d
   ```

   This will:
   - Start PostgreSQL database
   - Run database migrations
   - Start the FastAPI backend

2. **View logs**:
   ```bash
   docker-compose logs -f backend
   ```

3. **Stop the services**:
   ```bash
   docker-compose down
   ```

## API Documentation

Once the server is running, visit:

- **Swagger UI**: http://localhost:8000/docs
- **ReDoc**: http://localhost:8000/redoc

## API Endpoints

### Authentication
- `POST /api/auth/register` - Register a new user
- `POST /api/auth/login` - Login and get tokens
- `POST /api/auth/refresh` - Refresh access token
- `GET /api/auth/me` - Get current user info

### Study Sessions
- `POST /api/sessions` - Create a study session
- `GET /api/sessions` - List sessions (with filters)
- `GET /api/sessions/{id}` - Get session details
- `PUT /api/sessions/{id}` - Update session
- `DELETE /api/sessions/{id}` - Delete session
- `GET /api/sessions/stats/summary` - Get session statistics

### App Usage
- `POST /api/usage` - Create usage record
- `POST /api/usage/batch` - Create multiple usage records
- `GET /api/usage` - List usage records
- `GET /api/usage/stats` - Get usage statistics
- `DELETE /api/usage/{id}` - Delete usage record

### Focus Metrics
- `POST /api/metrics` - Create/update daily metric
- `GET /api/metrics` - List metrics by date range
- `GET /api/metrics/{date}` - Get metric for specific date
- `GET /api/metrics/trends/summary` - Get focus trends

### Distraction Events
- `POST /api/distractions` - Create distraction event
- `POST /api/distractions/batch` - Create multiple events
- `GET /api/distractions` - List distraction events
- `GET /api/distractions/analytics` - Get distraction analytics
- `DELETE /api/distractions/{id}` - Delete event

### App Classifications
- `POST /api/classifications` - Create classification
- `POST /api/classifications/batch` - Create multiple classifications
- `GET /api/classifications` - List classifications
- `GET /api/classifications/{id}` - Get classification
- `PUT /api/classifications/{id}` - Update classification
- `DELETE /api/classifications/{id}` - Delete classification

## Database Migrations

### Create a new migration
```bash
alembic revision --autogenerate -m "Description of changes"
```

### Apply migrations
```bash
alembic upgrade head
```

### Rollback migration
```bash
alembic downgrade -1
```

## Testing

Run tests with pytest:
```bash
pytest tests/ -v
```

Run with coverage:
```bash
pytest tests/ --cov=app --cov-report=html
```

## Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `DATABASE_URL` | PostgreSQL connection string | `postgresql://postgres:postgres@localhost:5432/focusmind` |
| `JWT_SECRET_KEY` | Secret key for JWT tokens | `your-secret-key-change-this-in-production` |
| `JWT_ALGORITHM` | JWT algorithm | `HS256` |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | Access token expiration time | `30` |
| `REFRESH_TOKEN_EXPIRE_DAYS` | Refresh token expiration time | `7` |
| `CORS_ORIGINS` | Allowed CORS origins (comma-separated) | `http://localhost:3000,http://localhost:8080` |
| `DEBUG` | Debug mode | `True` |

## Production Deployment

1. **Set secure environment variables**:
   - Generate a strong `JWT_SECRET_KEY`
   - Set `DEBUG=False`
   - Update `CORS_ORIGINS` to your frontend URL

2. **Use a production WSGI server** (already configured in Docker):
   ```bash
   uvicorn app.main:app --host 0.0.0.0 --port 8000 --workers 4
   ```

3. **Set up HTTPS** using a reverse proxy (nginx, Caddy, etc.)

4. **Regular backups** of the PostgreSQL database

## License

MIT License
