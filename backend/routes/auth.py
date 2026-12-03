
from flask import Blueprint, request, jsonify, current_app, g
from werkzeug.security import (
    generate_password_hash,
    check_password_hash
)
from mysql.connector import IntegrityError
from functools import wraps
from datetime import datetime, timedelta, timezone
import jwt

from backend.extensions import get_db_connection

auth_bp = Blueprint("auth", __name__, url_prefix="/api/auth")


# Generate JWT token after successful authentication
def generate_token(user_id, role):
    payload = {
        "sub": str(user_id),
        "role": role,
        "exp": datetime.now(timezone.utc) + timedelta(hours=12)
    }

    return jwt.encode(
        payload,
        current_app.config["JWT_SECRET_KEY"],
        algorithm="HS256"
    )


# Protect routes that require a logged-in user
def token_required(route_function):

    @wraps(route_function)
    def wrapper(*args, **kwargs):

        auth_header = request.headers.get("Authorization", "")

        if not auth_header.startswith("Bearer "):
            return jsonify({
                "status": "error",
                "message": "Authentication token is required"
            }), 401

        token = auth_header.split(" ", 1)[1].strip()

        try:
            payload = jwt.decode(
                token,
                current_app.config["JWT_SECRET_KEY"],
                algorithms=["HS256"]
            )

            user_id = int(payload["sub"])

        except (jwt.InvalidTokenError, ValueError, KeyError):
            return jsonify({
                "status": "error",
                "message": "Invalid or expired token"
            }), 401

        connection = None
        cursor = None

        try:
            connection = get_db_connection()
            cursor = connection.cursor(dictionary=True)

            cursor.execute("""
                SELECT user_id, full_name, email, role, is_active
                FROM users
                WHERE user_id = %s
            """, (user_id,))

            user = cursor.fetchone()

            if not user or not user["is_active"]:
                return jsonify({
                    "status": "error",
                    "message": "User account is inactive or unavailable"
                }), 401

            g.current_user = user

        except Exception:
            current_app.logger.exception(
                "Authentication verification failed"
            )
            return jsonify({
                "status": "error",
                "message": "Unable to verify authentication"
            }), 500

        finally:
            if cursor:
                cursor.close()
            if connection and connection.is_connected():
                connection.close()

        return route_function(*args, **kwargs)

    return wrapper


# CUSTOMER REGISTRATION
@auth_bp.route("/register", methods=["POST"])
def register():

    data = request.get_json(silent=True) or {}

    full_name = str(data.get("full_name") or "").strip()
    email = str(data.get("email") or "").strip().lower()
    phone = str(data.get("phone") or "").strip() or None
    password = data.get("password")

    if not full_name or not email or not password:
        return jsonify({
            "status": "error",
            "message": "Name, email and password are required"
        }), 400

    if len(full_name) > 100:
        return jsonify({
            "status": "error",
            "message": "Name must not exceed 100 characters"
        }), 400

    if len(email) > 150 or "@" not in email:
        return jsonify({
            "status": "error",
            "message": "Enter a valid email address"
        }), 400

    if not isinstance(password, str) or len(password) < 8:
        return jsonify({
            "status": "error",
            "message": "Password must contain at least 8 characters"
        }), 400

    if phone and len(phone) > 15:
        return jsonify({
            "status": "error",
            "message": "Phone number must not exceed 15 characters"
        }), 400

    password_hash = generate_password_hash(password)

    connection = None
    cursor = None

    try:
        connection = get_db_connection()
        cursor = connection.cursor()

        cursor.execute("""
            INSERT INTO users
            (full_name, email, phone, password_hash, role)
            VALUES (%s, %s, %s, %s, 'customer')
        """, (
            full_name,
            email,
            phone,
            password_hash
        ))

        user_id = cursor.lastrowid
        connection.commit()

        return jsonify({
            "status": "success",
            "message": "Customer registered successfully",
            "user": {
                "user_id": user_id,
                "full_name": full_name,
                "email": email,
                "role": "customer"
            }
        }), 201

    except IntegrityError:
        if connection:
            connection.rollback()

        return jsonify({
            "status": "error",
            "message": "Email or phone number is already registered"
        }), 409

    except Exception:
        if connection:
            connection.rollback()

        current_app.logger.exception("Registration failed")

        return jsonify({
            "status": "error",
            "message": "Registration could not be completed"
        }), 500

    finally:
        if cursor:
            cursor.close()
        if connection and connection.is_connected():
            connection.close()


# USER LOGIN
@auth_bp.route("/login", methods=["POST"])
def login():

    data = request.get_json(silent=True) or {}

    email = str(data.get("email") or "").strip().lower()
    password = data.get("password")

    if not email or not isinstance(password, str) or not password:
        return jsonify({
            "status": "error",
            "message": "Email and password are required"
        }), 400

    connection = None
    cursor = None

    try:
        connection = get_db_connection()
        cursor = connection.cursor(dictionary=True)

        cursor.execute("""
            SELECT user_id, full_name, email,
                   password_hash, role, is_active
            FROM users
            WHERE email = %s
        """, (email,))

        user = cursor.fetchone()

        if (
            not user
            or not user["is_active"]
            or not check_password_hash(
                user["password_hash"], password
            )
        ):
            return jsonify({
                "status": "error",
                "message": "Invalid email or password"
            }), 401

        token = generate_token(
            user["user_id"],
            user["role"]
        )

        return jsonify({
            "status": "success",
            "message": "Login successful",
            "token": token,
            "user": {
                "user_id": user["user_id"],
                "full_name": user["full_name"],
                "email": user["email"],
                "role": user["role"]
            }
        }), 200

    except Exception:
        current_app.logger.exception("Login failed")

        return jsonify({
            "status": "error",
            "message": "Login could not be completed"
        }), 500

    finally:
        if cursor:
            cursor.close()
        if connection and connection.is_connected():
            connection.close()


# GET LOGGED-IN USER DETAILS
@auth_bp.route("/me", methods=["GET"])
@token_required
def get_current_user():

    return jsonify({
        "status": "success",
        "user": {
            "user_id": g.current_user["user_id"],
            "full_name": g.current_user["full_name"],
            "email": g.current_user["email"],
            "role": g.current_user["role"]
        }
    }), 200
