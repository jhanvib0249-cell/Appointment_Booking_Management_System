
from flask import Flask, jsonify
from flask_cors import CORS

# Initialize Flask application
app = Flask(__name__)

# Allow frontend-backend communication
CORS(app)

# Home route
@app.route("/")
def home():
    return jsonify({
        "message": "Appointment Booking Management System Backend",
        "status": "Running Successfully"
    })

# Health check route
@app.route("/api/health")
def health_check():
    return jsonify({
        "status": "success",
        "message": "Backend is working properly"
    })

# Start Flask server
if __name__ == "__main__":
    app.run(
        host="127.0.0.1",
        port=5000,
        debug=True
    )
