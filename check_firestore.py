"""
Script chan doan Firestore - xem cau truc collection transactions va bookings
Chay: python check_firestore.py
"""
import firebase_admin
from firebase_admin import credentials, firestore

if not firebase_admin._apps:
    cred = credentials.Certificate("serviceAccountKey.json")
    firebase_admin.initialize_app(cred)

db = firestore.client()

print("\n" + "="*60)
print("KIEM TRA FIRESTORE COLLECTIONS")
print("="*60)

# 1. List all top-level collections
print("\n[1] Cac collection co trong Firestore:")
for col in db.collections():
    docs = list(col.limit(1).get())
    count = len(list(col.get()))
    print(f"  - {col.id}  ({count} docs)")

# 2. Check 'transactions' collection
print("\n[2] Kiem tra collection 'transactions' (3 docs dau):")
tx_docs = list(db.collection('transactions').limit(3).get())
if not tx_docs:
    print("  !! KHONG CO DOC NAO trong 'transactions'")
else:
    for d in tx_docs:
        data = d.to_dict()
        print(f"\n  ID: {d.id}")
        for k, v in data.items():
            print(f"    {k}: {v}")

# 3. Check 'bookings' collection
print("\n[3] Kiem tra collection 'bookings' (3 docs dau):")
bk_docs = list(db.collection('bookings').limit(3).get())
if not bk_docs:
    print("  !! KHONG CO DOC NAO trong 'bookings'")
else:
    for d in bk_docs:
        data = d.to_dict()
        print(f"\n  ID: {d.id}")
        for k, v in data.items():
            print(f"    {k}: {v}")

# 4. Try common alternative collection names
print("\n[4] Thu tim collection lien quan den giao dich:")
alt_names = ['payments', 'orders', 'invoices', 'wallet_transactions', 
             'payment_transactions', 'booking_payments']
for name in alt_names:
    docs = list(db.collection(name).limit(1).get())
    if docs:
        print(f"  >> Tim thay collection '{name}' voi du lieu!")
    else:
        print(f"  - '{name}': trong")

print("\n" + "="*60)
print("XONG! Xem ket qua o tren de biet cau truc du lieu")
print("="*60 + "\n")
