"""
Script tao tai khoan Admin moi trong Firebase Auth + Firestore.
Chay: python create_admin.py
"""
import firebase_admin
from firebase_admin import credentials, auth, firestore
from datetime import datetime, timezone

ADMIN_EMAIL = "admin@badminton.com"
ADMIN_PASSWORD = "Admin@123456"
ADMIN_NAME = "Super Admin"
ADMIN_PHONE = "0900000000"

def create_admin():
    if not firebase_admin._apps:
        cred = credentials.Certificate("serviceAccountKey.json")
        firebase_admin.initialize_app(cred)

    db = firestore.client()
    print(f"\nTao tai khoan admin: {ADMIN_EMAIL}")

    try:
        user = auth.get_user_by_email(ADMIN_EMAIL)
        print(f"  User da ton tai (UID: {user.uid})")
        auth.update_user(user.uid, password=ADMIN_PASSWORD, display_name=ADMIN_NAME)
        print(f"  Da cap nhat password moi!")
        uid = user.uid
    except auth.UserNotFoundError:
        user = auth.create_user(
            email=ADMIN_EMAIL,
            password=ADMIN_PASSWORD,
            display_name=ADMIN_NAME,
            disabled=False,
        )
        uid = user.uid
        print(f"  Da tao user moi (UID: {uid})")

    user_data = {
        "firebase_uid": uid,
        "full_name": ADMIN_NAME,
        "email": ADMIN_EMAIL,
        "phone": ADMIN_PHONE,
        "gender": "Nam",
        "avatar_base64": "",
        "role": "admin",
        "skill_level": "Chuyen nghiep",
        "reliability_score": 100,
        "wallet_balance": 0,
        "is_active": True,
        "created_at": datetime.now(timezone.utc),
    }
    db.collection("users").document(uid).set(user_data, merge=True)
    print(f"  Da luu Firestore users/{uid} voi role=admin")

    print("\n" + "="*50)
    print("TAI KHOAN ADMIN DA SAN SANG!")
    print("="*50)
    print(f"  Email   : {ADMIN_EMAIL}")
    print(f"  Password: {ADMIN_PASSWORD}")
    print(f"  Role    : admin")
    print(f"  UID     : {uid}")
    print("="*50)

if __name__ == "__main__":
    create_admin()
