from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import StreamingResponse
from pydantic import BaseModel
from google import genai
import os
import sys
import io
import random
import socket
import signal
import subprocess
from datetime import datetime, timedelta, timezone
from dotenv import load_dotenv

# ── Auto-free port 8000 before starting ──────────────────────────────────────
def _free_port(port: int = 8000):
    """Kill any process currently listening on `port` so uvicorn can bind."""
    try:
        import psutil
        for conn in psutil.net_connections(kind='tcp'):
            if conn.laddr.port == port and conn.status == 'LISTEN':
                try:
                    psutil.Process(conn.pid).kill()
                    print(f"[startup] Freed port {port} (killed PID {conn.pid})")
                except Exception:
                    pass
    except Exception:
        # psutil.net_connections requires root on macOS (AccessDenied), or psutil is missing
        if sys.platform == "win32":
            try:
                result = subprocess.check_output(
                    f'netstat -ano | findstr ":{port} "', shell=True, text=True, stderr=subprocess.DEVNULL
                )
                for line in result.splitlines():
                    parts = line.split()
                    if parts and parts[-1].isdigit():
                        pid = int(parts[-1])
                        subprocess.call(f'taskkill /F /PID {pid}', shell=True,
                                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                        print(f"[startup] Freed port {port} (killed PID {pid})")
            except Exception:
                pass
        else:
            try:
                result = subprocess.check_output(
                    f'lsof -ti :{port}', shell=True, text=True, stderr=subprocess.DEVNULL
                )
                for line in result.splitlines():
                    if line.strip().isdigit():
                        os.kill(int(line.strip()), signal.SIGKILL)
                        print(f"[startup] Freed port {port} (killed PID {line.strip()})")
            except Exception:
                pass

_free_port(8000)
# ─────────────────────────────────────────────────────────────────────────────

# Configure stdout/stderr to use UTF-8 to prevent encoding crashes on Windows
if sys.stdout.encoding != 'utf-8':
    try:
        sys.stdout.reconfigure(encoding='utf-8')
    except Exception:
        pass
if sys.stderr.encoding != 'utf-8':
    try:
        sys.stderr.reconfigure(encoding='utf-8')
    except Exception:
        pass

# Import Firebase Admin
import firebase_admin
from firebase_admin import credentials, firestore

# Import python-docx
import docx
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import nsdecls, qn

# Load Environment API Key
load_dotenv()
api_key = os.getenv("GOOGLE_AI_API_KEY")

client = None
if api_key:
    client = genai.Client(api_key=api_key)
    print("🚀 Đã sẵn sàng nhận API Key mới!")
else:
    print("⚠️ CẢNH BÁO: Hãy dán API Key mới vào file .env")

# Initialize Firebase Admin SDK ONLY if serviceAccountKey.json exists to avoid hangs on GCP metadata server
db = None
firebase_initialized = False
try:
    if os.path.exists("serviceAccountKey.json"):
        cred = credentials.Certificate("serviceAccountKey.json")
        firebase_admin.initialize_app(cred)
        firebase_initialized = True
        db = firestore.client()
        print("🚀 Firebase Admin SDK initialized successfully with serviceAccountKey.json!")
    else:
        print("⚠️ CẢNH BÁO: Không tìm thấy serviceAccountKey.json. Server chạy ở chế độ GIẢ LẬP (MOCK).")
        db = None
except Exception as e:
    print(f"⚠️ Lỗi khởi tạo Firebase Admin SDK: {e}. Chạy ở chế độ GIẢ LẬP (MOCK).")
    db = None

app = FastAPI()
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

class ChatRequest(BaseModel):
    message: str
    context: str = ""

@app.post("/chat")
async def chat_endpoint(request: ChatRequest):
    if not client:
        raise HTTPException(status_code=500, detail="API Key chưa được cập nhật trong .env")
    
    try:
        target_model = 'gemini-flash-latest'
        print(f"💬 Đang xử lý tin nhắn với Key mới (Model: {target_model})")
        
        prompt = f"Bạn là trợ lý AI của BadmintonApp. Ngữ cảnh: {request.context}\nCâu hỏi: {request.message}"
        
        response = client.models.generate_content(
            model=target_model, 
            contents=prompt
        )
        
        return {"response": response.text}
            
    except Exception as e:
        print(f"❌ LỖI: {e}")
        raise HTTPException(status_code=500, detail=str(e))

# Helpers for Firestore datetime parsing
def parse_firestore_datetime(val):
    if not val:
        return None
    # If it is already a datetime object (firebase-admin returns timezone-aware datetime for Firestore timestamps)
    if isinstance(val, datetime):
        # Make sure it is timezone-aware (UTC)
        if val.tzinfo is None:
            return val.replace(tzinfo=timezone.utc)
        return val
    # If it's a string, try parsing it
    if isinstance(val, str):
        try:
            dt = datetime.fromisoformat(val.replace("Z", "+00:00"))
            if dt.tzinfo is None:
                dt = dt.replace(tzinfo=timezone.utc)
            return dt
        except Exception:
            pass
        try:
            parts = val.split('/')
            if len(parts) == 3:
                dt = datetime(int(parts[2]), int(parts[1]), int(parts[0]), tzinfo=timezone.utc)
                return dt
        except Exception:
            pass
    return None

# Helper to generate mock data if Firestore fails or credentials missing
def generate_mock_report(range_type: str):
    now = datetime.now()
    if range_type == 'today':
        days = 1
        num_bookings = 12
        num_transactions = 10
        new_users = 4
    elif range_type == '7days':
        days = 7
        num_bookings = 74
        num_transactions = 68
        new_users = 22
    else: # 30days
        days = 30
        num_bookings = 312
        num_transactions = 295
        new_users = 95
        
    revenue_by_date = []
    total_revenue = 0
    for i in range(days):
        date_str = (now - timedelta(days=days - 1 - i)).strftime("%Y-%m-%d")
        day_of_week = (now - timedelta(days=days - 1 - i)).weekday()
        base_revenue = 600000 if day_of_week >= 5 else 300000
        amount = base_revenue + random.randint(-50000, 150000)
        amount = max(0, round(amount, -3))
        revenue_by_date.append({"date": date_str, "amount": amount})
        total_revenue += amount
        
    mock_bookings = []
    courts = ["Sân Số 1 - Premium", "Sân Số 2 - Standard", "Sân Số 3 - Practice", "Sân Số 4 - Standard"]
    users = ["Nguyễn Văn A", "Trần Thị B", "Lê Hoàng C", "Phạm Minh D", "Võ Hoàng Nam", "Đỗ Hải Yến"]
    statuses = ["confirmed", "completed", "cancelled"]
    
    for i in range(min(num_bookings, 20)):
        b_date = now - timedelta(days=random.randint(0, days - 1))
        start_hour = random.randint(6, 21)
        start_time = f"{start_hour:02d}:00"
        end_time = f"{(start_hour + 2):02d}:00"
        
        mock_bookings.append({
            "id": f"mock_bk_{i:03d}",
            "court_name": random.choice(courts),
            "user_name": random.choice(users),
            "booking_date": b_date.strftime("%Y-%m-%d"),
            "start_time": start_time,
            "end_time": end_time,
            "created_at": b_date.isoformat(),
            "status": random.choices(statuses, weights=[0.7, 0.2, 0.1])[0]
        })
    mock_bookings.sort(key=lambda x: (x["booking_date"], x["start_time"]), reverse=True)
    
    mock_transactions = []
    for i in range(min(num_transactions, 20)):
        tx_date = now - timedelta(days=random.randint(0, days - 1))
        amount = random.randint(100000, 300000)
        mock_transactions.append({
            "id": f"mock_tx_{i:03d}",
            "user_name": random.choice(users),
            "amount": amount,
            "payment_method": random.choice(["Chuyển khoản", "Ví điện tử"]),
            "status": "confirmed",
            "created_at": tx_date.isoformat()
        })
    mock_transactions.sort(key=lambda x: x["created_at"], reverse=True)
        
    return {
        "is_mock": True,
        "summary": {
            "user_count": 150 + new_users,
            "new_user_count": new_users,
            "court_count": 4,
            "booking_count": num_bookings,
            "total_revenue": total_revenue
        },
        "revenue_by_date": revenue_by_date,
        "bookings": mock_bookings,
        "transactions": mock_transactions
    }

# Core data retrieval from Firestore
def get_report_data(range_type: str):
    if not db:
        print("⚠️ Firestore client not initialized. Using mock fallback.")
        return generate_mock_report(range_type)
        
    try:
        now = datetime.now(timezone.utc)
        if range_type == 'today':
            start_date = datetime(now.year, now.month, now.day, tzinfo=timezone.utc)
            days = 1
        elif range_type == '7days':
            start_date = datetime(now.year, now.month, now.day, tzinfo=timezone.utc) - timedelta(days=6)
            days = 7
        elif range_type == '30days':
            start_date = datetime(now.year, now.month, now.day, tzinfo=timezone.utc) - timedelta(days=29)
            days = 30
        else:
            raise ValueError("Invalid range type")
            
        end_date = start_date + timedelta(days=days)
        
        # Get users
        users_docs = db.collection('users').get()
        total_users = len(users_docs)
        
        new_users_count = 0
        for doc in users_docs:
            u_data = doc.to_dict()
            created_at = parse_firestore_datetime(u_data.get('created_at'))
            if created_at and start_date <= created_at < end_date:
                new_users_count += 1
                
        # Get courts
        courts_docs = db.collection('sub_courts').get()
        total_courts = len(courts_docs)
        
        # Get bookings
        bookings_docs = db.collection('bookings').get()
        filtered_bookings = []
        
        for doc in bookings_docs:
            b_data = doc.to_dict()
            b_data['id'] = doc.id
            
            created_at = parse_firestore_datetime(b_data.get('created_at'))
            booking_date = parse_firestore_datetime(b_data.get('booking_date'))
            target_date = created_at or booking_date
            
            if target_date and start_date <= target_date < end_date:
                court_id = b_data.get('court_id') or b_data.get('sub_court_id')
                if court_id and not b_data.get('court_name') and not b_data.get('sub_court_name'):
                    for c_doc in courts_docs:
                        if c_doc.id == court_id:
                            b_data['court_name'] = c_doc.to_dict().get('sub_court_name') or c_doc.to_dict().get('name')
                            break
                filtered_bookings.append(b_data)
                
        # Get transactions — Firestore dùng status='success' (không phải 'confirmed')
        tx_docs_success = db.collection('transactions').where('status', '==', 'success').get()
        tx_docs_confirmed = db.collection('transactions').where('status', '==', 'confirmed').get()
        tx_docs = list(tx_docs_success) + list(tx_docs_confirmed)
        filtered_transactions = []
        total_revenue = 0.0
        
        revenue_by_date = []
        for i in range(days):
            date_str = (start_date + timedelta(days=i)).strftime("%Y-%m-%d")
            revenue_by_date.append({"date": date_str, "amount": 0.0})
            
        for doc in tx_docs:
            tx_data = doc.to_dict()
            tx_data['id'] = doc.id
            
            created_at = parse_firestore_datetime(tx_data.get('created_at'))
            if created_at and start_date <= created_at < end_date:
                amount = float(tx_data.get('amount') or 0)
                total_revenue += amount
                filtered_transactions.append(tx_data)
                
                tx_date_str = created_at.strftime("%Y-%m-%d")
                for item in revenue_by_date:
                    if item['date'] == tx_date_str:
                        item['amount'] += amount
                        break
                        
        filtered_bookings.sort(key=lambda x: parse_firestore_datetime(x.get('created_at')) or datetime.min, reverse=True)
        filtered_transactions.sort(key=lambda x: parse_firestore_datetime(x.get('created_at')) or datetime.min, reverse=True)
        
        formatted_bookings = []
        for b in filtered_bookings:
            created_at_dt = parse_firestore_datetime(b.get('created_at'))
            formatted_bookings.append({
                "id": b['id'],
                "court_name": b.get('court_name') or b.get('sub_court_name') or f"Sân {b.get('sub_court_id')}",
                "user_name": b.get('user_name') or b.get('full_name') or b.get('player_name') or "Khách",
                "booking_date": b.get('booking_date') if isinstance(b.get('booking_date'), str) else (parse_firestore_datetime(b.get('booking_date')).strftime("%Y-%m-%d") if parse_firestore_datetime(b.get('booking_date')) else ""),
                "start_time": b.get('start_time') or "",
                "end_time": b.get('end_time') or "",
                "created_at": created_at_dt.isoformat() if created_at_dt else "",
                "status": b.get('status') or "pending"
            })
            
        formatted_transactions = []
        for tx in filtered_transactions:
            created_at_dt = parse_firestore_datetime(tx.get('created_at'))
            formatted_transactions.append({
                "id": tx['id'],
                "user_name": tx.get('user_name') or tx.get('full_name') or "Khách",
                "amount": float(tx.get('amount') or 0),
                "payment_method": tx.get('payment_method') or "Chuyển khoản",
                "status": tx.get('status') or "pending",
                "created_at": created_at_dt.isoformat() if created_at_dt else ""
            })
            
        return {
            "is_mock": False,
            "summary": {
                "user_count": total_users,
                "new_user_count": new_users_count,
                "court_count": total_courts,
                "booking_count": len(filtered_bookings),
                "total_revenue": total_revenue
            },
            "revenue_by_date": revenue_by_date,
            "bookings": formatted_bookings[:50],
            "transactions": formatted_transactions[:50]
        }
    except Exception as e:
        print(f"❌ Error querying Firestore: {e}. Falling back to mock data.")
        return generate_mock_report(range_type)

# XML helpers to color & style docx tables
def set_cell_background(cell, fill_hex):
    tcPr = cell._tc.get_or_add_tcPr()
    shd = parse_xml(f'<w:shd {nsdecls("w")} w:fill="{fill_hex}"/>')
    tcPr.append(shd)

def set_cell_margins(cell, top=100, bottom=100, left=150, right=150):
    tcPr = cell._tc.get_or_add_tcPr()
    tcMar = OxmlElement('w:tcMar')
    for m, val in [('w:top', top), ('w:bottom', bottom), ('w:left', left), ('w:right', right)]:
        node = OxmlElement(m)
        node.set(qn('w:w'), str(val))
        node.set(qn('w:type'), 'dxa')
        tcMar.append(node)
    tcPr.append(tcMar)

def create_word_report(data, range_type: str):
    doc = Document()
    
    # Configure page margins
    sections = doc.sections
    for section in sections:
        section.top_margin = Inches(0.8)
        section.bottom_margin = Inches(0.8)
        section.left_margin = Inches(0.8)
        section.right_margin = Inches(0.8)
        
    COLOR_PRIMARY = RGBColor(74, 97, 54)      # #4A6136 (Primary Green)
    COLOR_SECONDARY = RGBColor(122, 163, 91)   # #7AA35B (Light Green)
    COLOR_DARK = RGBColor(51, 51, 51)          # #333333 (Charcoal Text)
    
    # 1. Title / Header Block
    title = doc.add_paragraph()
    title_run = title.add_run("BÁO CÁO THỐNG KÊ QUẢN TRỊ")
    title_run.font.name = 'Arial'
    title_run.font.size = Pt(20)
    title_run.font.bold = True
    title_run.font.color.rgb = COLOR_PRIMARY
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    
    range_lbl = "Hôm nay" if range_type == "today" else ("7 ngày qua" if range_type == "7days" else "30 ngày qua")
    subtitle = doc.add_paragraph()
    sub_run = subtitle.add_run(f"Thời gian báo cáo: {range_lbl} | Ngày xuất: {datetime.now().strftime('%d/%m/%Y %H:%M')}")
    sub_run.font.name = 'Arial'
    sub_run.font.size = Pt(11)
    sub_run.font.italic = True
    sub_run.font.color.rgb = COLOR_SECONDARY
    subtitle.alignment = WD_ALIGN_PARAGRAPH.CENTER
    
    doc.add_paragraph().paragraph_format.space_after = Pt(15)
    
    # 2. Key Metrics Summary Section
    h1 = doc.add_paragraph()
    h1_run = h1.add_run("I. TỔNG QUAN CHỈ SỐ")
    h1_run.font.name = 'Arial'
    h1_run.font.size = Pt(13)
    h1_run.font.bold = True
    h1_run.font.color.rgb = COLOR_PRIMARY
    h1.paragraph_format.space_before = Pt(10)
    h1.paragraph_format.space_after = Pt(6)
    
    sum_table = doc.add_table(rows=6, cols=2)
    sum_table.alignment = WD_TABLE_ALIGNMENT.CENTER
    sum_data = [
        ("Chỉ số", "Giá trị"),
        ("Tổng số người dùng", f"{data['summary']['user_count']} người"),
        ("Người dùng mới đăng ký", f"{data['summary']['new_user_count']} người"),
        ("Tổng số sân cầu lông", f"{data['summary']['court_count']} sân"),
        ("Số lượt đặt sân trong kỳ", f"{data['summary']['booking_count']} lượt"),
        ("Doanh thu thực nhận (VND)", f"{data['summary']['total_revenue']:,.0f} đ")
    ]
    
    for row_idx, (metric, value) in enumerate(sum_data):
        row = sum_table.rows[row_idx]
        row.cells[0].text = metric
        row.cells[1].text = value
        
        # Styling
        for cell_idx, cell in enumerate(row.cells):
            set_cell_margins(cell, top=120, bottom=120, left=150, right=150)
            p = cell.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            run = p.runs[0]
            run.font.name = 'Arial'
            run.font.size = Pt(10.5)
            
            if row_idx == 0:
                set_cell_background(cell, "4A6136")
                run.font.bold = True
                run.font.color.rgb = RGBColor(255, 255, 255)
            elif row_idx == 5:
                set_cell_background(cell, "E5E5CA")
                run.font.bold = True
                run.font.color.rgb = COLOR_PRIMARY
            else:
                if row_idx % 2 == 0:
                    set_cell_background(cell, "F9F9F5")
                run.font.color.rgb = COLOR_DARK
                
    doc.add_paragraph().paragraph_format.space_after = Pt(20)
    
    # 3. Revenue Details Section
    h2 = doc.add_paragraph()
    h2_run = h2.add_run("II. CHI TIẾT DOANH THU THEO NGÀY")
    h2_run.font.name = 'Arial'
    h2_run.font.size = Pt(13)
    h2_run.font.bold = True
    h2_run.font.color.rgb = COLOR_PRIMARY
    h2.paragraph_format.space_before = Pt(10)
    h2.paragraph_format.space_after = Pt(6)
    
    rev_table = doc.add_table(rows=1 + len(data['revenue_by_date']), cols=2)
    rev_table.alignment = WD_TABLE_ALIGNMENT.CENTER
    
    # Header
    hdr = rev_table.rows[0]
    hdr.cells[0].text = "Ngày"
    hdr.cells[1].text = "Doanh thu (VND)"
    for cell in hdr.cells:
        set_cell_margins(cell, top=100, bottom=100, left=150, right=150)
        set_cell_background(cell, "7AA35B")
        p = cell.paragraphs[0]
        p.paragraph_format.space_after = Pt(0)
        run = p.runs[0]
        run.font.name = 'Arial'
        run.font.size = Pt(10.5)
        run.font.bold = True
        run.font.color.rgb = RGBColor(255, 255, 255)
        
    for idx, rev in enumerate(data['revenue_by_date']):
        row = rev_table.rows[idx + 1]
        row.cells[0].text = rev['date']
        row.cells[1].text = f"{rev['amount']:,.0f} đ"
        
        for cell_idx, cell in enumerate(row.cells):
            set_cell_margins(cell, top=80, bottom=80, left=150, right=150)
            if idx % 2 == 1:
                set_cell_background(cell, "F9F9F5")
            p = cell.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            run = p.runs[0]
            run.font.name = 'Arial'
            run.font.size = Pt(10)
            run.font.color.rgb = COLOR_DARK
            
    doc.add_paragraph().paragraph_format.space_after = Pt(20)
    
    # 4. Bookings Log Section
    h3 = doc.add_paragraph()
    h3_run = h3.add_run("III. DANH SÁCH ĐẶT SÂN TRONG KỲ (MỚI NHẤT)")
    h3_run.font.name = 'Arial'
    h3_run.font.size = Pt(13)
    h3_run.font.bold = True
    h3_run.font.color.rgb = COLOR_PRIMARY
    h3.paragraph_format.space_before = Pt(10)
    h3.paragraph_format.space_after = Pt(6)
    
    bookings = data.get('bookings', [])
    if not bookings:
        empty_p = doc.add_paragraph("Không có lượt đặt sân nào ghi nhận trong kỳ.")
        empty_p.runs[0].font.italic = True
        empty_p.runs[0].font.size = Pt(10.5)
    else:
        bk_table = doc.add_table(rows=1 + len(bookings), cols=5)
        bk_table.alignment = WD_TABLE_ALIGNMENT.CENTER
        
        headers = ["Khách hàng", "Sân", "Ngày chơi", "Khung giờ", "Trạng thái"]
        for cell_idx, h_text in enumerate(headers):
            cell = bk_table.rows[0].cells[cell_idx]
            cell.text = h_text
            set_cell_margins(cell, top=100, bottom=100, left=120, right=120)
            set_cell_background(cell, "4A6136")
            p = cell.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            run = p.runs[0]
            run.font.name = 'Arial'
            run.font.size = Pt(10)
            run.font.bold = True
            run.font.color.rgb = RGBColor(255, 255, 255)
            
        for idx, bk in enumerate(bookings):
            row = bk_table.rows[idx + 1]
            row.cells[0].text = bk['user_name']
            row.cells[1].text = bk['court_name']
            row.cells[2].text = bk['booking_date']
            row.cells[3].text = f"{bk['start_time']} - {bk['end_time']}"
            
            status_map = {"confirmed": "Đã xác nhận", "completed": "Hoàn thành", "cancelled": "Đã hủy"}
            row.cells[4].text = status_map.get(bk['status'], bk['status'])
            
            for cell_idx, cell in enumerate(row.cells):
                set_cell_margins(cell, top=80, bottom=80, left=120, right=120)
                if idx % 2 == 1:
                    set_cell_background(cell, "F9F9F5")
                p = cell.paragraphs[0]
                p.paragraph_format.space_after = Pt(0)
                run = p.runs[0]
                run.font.name = 'Arial'
                run.font.size = Pt(9.5)
                run.font.color.rgb = COLOR_DARK
                
                # Color status column
                if cell_idx == 4:
                    if bk['status'] in ["confirmed", "completed"]:
                        run.font.bold = True
                        run.font.color.rgb = RGBColor(46, 125, 50)
                    elif bk['status'] == "cancelled":
                        run.font.italic = True
                        run.font.color.rgb = RGBColor(198, 40, 40)
                        
    doc.add_paragraph().paragraph_format.space_after = Pt(20)
    
    # 5. Transactions Log Section
    h4 = doc.add_paragraph()
    h4_run = h4.add_run("IV. LỊCH SỬ GIAO DỊCH (XÁC NHẬN)")
    h4_run.font.name = 'Arial'
    h4_run.font.size = Pt(13)
    h4_run.font.bold = True
    h4_run.font.color.rgb = COLOR_PRIMARY
    h4.paragraph_format.space_before = Pt(10)
    h4.paragraph_format.space_after = Pt(6)
    
    transactions = data.get('transactions', [])
    if not transactions:
        empty_tx = doc.add_paragraph("Không có giao dịch thành công nào ghi nhận.")
        empty_tx.runs[0].font.italic = True
        empty_tx.runs[0].font.size = Pt(10.5)
    else:
        tx_table = doc.add_table(rows=1 + len(transactions), cols=4)
        tx_table.alignment = WD_TABLE_ALIGNMENT.CENTER
        
        headers_tx = ["Khách hàng", "Số tiền", "Thanh toán", "Trạng thái"]
        for cell_idx, h_text in enumerate(headers_tx):
            cell = tx_table.rows[0].cells[cell_idx]
            cell.text = h_text
            set_cell_margins(cell, top=100, bottom=100, left=150, right=150)
            set_cell_background(cell, "7AA35B")
            p = cell.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            run = p.runs[0]
            run.font.name = 'Arial'
            run.font.size = Pt(10)
            run.font.bold = True
            run.font.color.rgb = RGBColor(255, 255, 255)
            
        for idx, tx in enumerate(transactions):
            row = tx_table.rows[idx + 1]
            row.cells[0].text = tx['user_name']
            row.cells[1].text = f"{tx['amount']:,.0f} đ"
            row.cells[2].text = tx['payment_method']
            row.cells[3].text = "Thành công" if tx['status'] == "confirmed" else tx['status']
            
            for cell_idx, cell in enumerate(row.cells):
                set_cell_margins(cell, top=80, bottom=80, left=150, right=150)
                if idx % 2 == 1:
                    set_cell_background(cell, "F9F9F5")
                p = cell.paragraphs[0]
                p.paragraph_format.space_after = Pt(0)
                run = p.runs[0]
                run.font.name = 'Arial'
                run.font.size = Pt(9.5)
                run.font.color.rgb = COLOR_DARK
                
                if cell_idx == 3:
                    run.font.bold = True
                    run.font.color.rgb = RGBColor(46, 125, 50)
                    
    # Sign off
    doc.add_paragraph().paragraph_format.space_before = Pt(30)
    sig_p = doc.add_paragraph()
    sig_p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    sig_run = sig_p.add_run("Người lập báo cáo\n\n\n\nQuản Trị Viên Hệ Thống")
    sig_run.font.name = 'Arial'
    sig_run.font.size = Pt(10.5)
    sig_run.font.bold = True
    sig_run.font.color.rgb = COLOR_DARK
    
    # Save to buffer
    buffer = io.BytesIO()
    doc.save(buffer)
    buffer.seek(0)
    return buffer

@app.get("/admin/reports")
async def admin_reports_endpoint(range: str = Query('today', pattern="^(today|7days|30days)$")):
    try:
        report = get_report_data(range)
        return report
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/admin/reports/export")
async def admin_reports_export_endpoint(range: str = Query('today', pattern="^(today|7days|30days)$")):
    try:
        data = get_report_data(range)
        doc_buffer = create_word_report(data, range)
        
        filename = f"Bao_cao_admin_{range}_{datetime.now().strftime('%Y%m%d_%H%M%S')}.docx"

        # ── Tự động lưu file vào Desktop của máy tính Windows ──────────────
        try:
            desktop_path = os.path.join(os.path.expanduser("~"), "Desktop")
            os.makedirs(desktop_path, exist_ok=True)
            save_path = os.path.join(desktop_path, filename)
            # doc_buffer is a BytesIO — read its bytes then reset to send to app
            raw_bytes = doc_buffer.read()
            with open(save_path, "wb") as f:
                f.write(raw_bytes)
            print(f"✅ Đã lưu báo cáo vào Desktop: {save_path}")
            # Reset buffer so StreamingResponse can read it again
            doc_buffer = io.BytesIO(raw_bytes)
        except Exception as save_err:
            print(f"⚠️ Không thể lưu file lên Desktop: {save_err}")
        # ───────────────────────────────────────────────────────────────────

        return StreamingResponse(
            doc_buffer,
            media_type="application/vnd.openxmlformats-officedocument.wordprocessingml.document",
            headers={"Content-Disposition": f"attachment; filename={filename}"}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
