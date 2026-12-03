
from flask import Flask, jsonify
from flask_cors import CORS

from backend.extensions import get_db_connection
from backend.config import JWT_SECRET_KEY
from backend.routes.auth import auth_bp

app = Flask(__name__)

app.config["JWT_SECRET_KEY"] = JWT_SECRET_KEY

CORS(app)

# Register authentication APIs
app.register_blueprint(auth_bp)


@app.route("/", methods=["GET"])
def home():
    return jsonify({
        "message": "Appointment Booking Management System",
        "status": "Backend is running"
    })


@app.route("/api/health", methods=["GET"])
def health_check():
    return jsonify({
        "status": "success",
        "message": "Flask API is working"
    })


@app.route("/api/db-test", methods=["GET"])
def database_test():

    connection = None
    cursor = None

    try:
        connection = get_db_connection()
        cursor = connection.cursor(dictionary=True)

        cursor.execute("""
            SELECT
                DATABASE() AS database_name,
                COUNT(*) AS total_users
            FROM users
        """)

        result = cursor.fetchone()

        return jsonify({
            "status": "success",
            "message": "MySQL connected successfully",
            "database": result["database_name"],
            "total_users": result["total_users"]
        })

    except Exception:
        app.logger.exception("Database connection failed")

        return jsonify({
            "status": "error",
            "message": "Unable to connect to MySQL"
        }), 500

    finally:
        if cursor:
            cursor.close()

        if connection and connection.is_connected():
            connection.close()


if __name__ == "__main__":
    app.run(
        host="127.0.0.1",
        port=5000,
        debug=True
    )
