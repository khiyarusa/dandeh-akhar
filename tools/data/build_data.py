#!/usr/bin/env python3
"""Authoring source for game data. Emits data/*.json deterministically."""
from __future__ import annotations
import json, os, shutil, math, zlib

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DATA = os.path.join(ROOT, "data")
LOC = {}

def fa(key, text):
    LOC[key] = text
    return key

# ---------------------------------------------------------------- balance
BALANCE = {
    "schema_version": 2,
    "sim": {
        "fixed_hz": 60,
        "air_density": 1.225,
        "gravity": 9.81,
        "launch": {
            "spin_time": 0.58, "spin_grip": 0.52, "bog_time": 0.50,
            "bog_torque": 0.42, "perfect_grip": 1.08,
            "max_stage_rpm": 7000.0, "slip_speed_mps": 3.6
        },
        "shift": {
            "min_time": 0.055, "early_frac": 0.55, "early_time": 0.22,
            "early_torque": 0.62, "overrev_time": 0.30,
            "auto_frac": 0.955, "downshift_time": 0.07
        },
        "traction": {
            "rear_bias": 0.60, "transfer": 0.11, "transfer_speed": 19.0
        },
        "boost": {
            "gain": 0.78, "lag_base": 0.34, "lag_rpm": 2700.0,
            "min_rpm": 1200.0
        },
        "heat": {
            "rise": 2.9, "boost_rise": 4.0, "cool": 6.5,
            "limit": 100.0, "penalty": 0.30, "range": 28.0
        },
        "tuning": {
            "final_drive_min": 3.20, "final_drive_max": 4.90,
            "tire_pressure_min": 0.85, "tire_pressure_max": 1.15,
            "pressure_grip_loss_high": 0.90, "pressure_grip_gain_low": 0.35,
            "pressure_rr_drop_high": 0.60, "pressure_rr_gain_low": 0.80
        },
        "wear": {
            "engine_power_loss": 0.13, "tire_grip_loss": 0.16,
            "gearbox_time_gain": 0.32, "body_drag_gain": 0.028,
            "per_race": {"engine": 2.6, "gearbox": 1.5, "tires": 3.4, "body": 1.1},
            "per_test_run": 0.25,
            "bonus_shift_wear": 0.5,
            "penalty_overrev_wear": 0.8
        }
    },
    "economy": {
        "starting_currency": 1500,
        "repair_cost_per_wear": {"engine": 2.3, "gearbox": 2.4, "tires": 1.35, "body": 1.6},
        "series_bonus": {"rookie": 450, "street": 900, "legend": 1600},
        "test_run_reward": 0,
        "price_currency_name": "تومان"
    },
    "series_unlock_wins": {"rookie": 0, "street": 2, "legend": 3},
    "worst_start_condition": {"engine": 36, "gearbox": 24, "tires": 40, "body": 28},
    "bought_condition": {"engine": 18, "gearbox": 10, "tires": 22, "body": 14}
}

# ---------------------------------------------------------------- cars
CARS = {
    "coupe_01": {
        "id": "coupe_01", "name": "کوپهٔ آرمان", "class": "coupe", "price": 0,
        "desc": "کوپهٔ اسپرت با دیفرانسیل عقب و شاسی متعادل؛ پایه‌ای عالی برای تیونینگ. نمونهٔ کارگاه کمی فرسوده است.",
        "mass_kg": 1180, "wheelbase_m": 2.62, "weight_distribution": 0.52,
        "drag_cd": 0.31, "frontal_area_m2": 1.95, "drivetrain_efficiency": 0.90,
        "engine": {
            "torque_curve": [[1000, 150], [2500, 235], [4200, 280], [5600, 262], [6800, 205], [7600, 110]],
            "redline_rpm": 7200, "max_rpm": 7600, "idle_rpm": 950,
            "launch_rpm": 3300, "launch_window_rpm": 650
        },
        "gearbox": {"ratios": [3.35, 2.05, 1.42, 1.05, 0.84, 0.70], "final_drive": 3.90, "shift_time": 0.19, "shift_precision": 0.72},
        "tires": {"grip": 1.02, "rolling_resistance": 0.014, "launch_grip": 1.0},
        "paints": ["sunset", "teal", "crimson", "ivory", "midnight"],
        "sprite": "coupe_01"
    },
    "hatch_01": {
        "id": "hatch_01", "name": "هاچ‌بک چابک", "class": "hatch", "price": 1600,
        "desc": "هاچ‌بک سبک و چابک؛ با وزن کم در پرتاب بی‌رقیب است، اما در سرعت‌های بالا نفس کم می‌آورد.",
        "mass_kg": 940, "wheelbase_m": 2.42, "weight_distribution": 0.58,
        "drag_cd": 0.33, "frontal_area_m2": 1.85, "drivetrain_efficiency": 0.91,
        "engine": {
            "torque_curve": [[1000, 108], [2800, 168], [4600, 196], [6000, 172], [7000, 120], [7400, 60]],
            "redline_rpm": 7000, "max_rpm": 7400, "idle_rpm": 900,
            "launch_rpm": 3000, "launch_window_rpm": 600
        },
        "gearbox": {"ratios": [3.60, 2.10, 1.45, 1.08, 0.86], "final_drive": 4.10, "shift_time": 0.16, "shift_precision": 0.78},
        "tires": {"grip": 1.0, "rolling_resistance": 0.013, "launch_grip": 1.0},
        "paints": ["sunset", "teal", "crimson", "ivory", "midnight"],
        "sprite": "hatch_01"
    },
    "muscle_01": {
        "id": "muscle_01", "name": "رعد کلاسیک", "class": "muscle", "price": 3400,
        "desc": "ماسل‌کار کلاسیک با گشتاور فراوان در دور پایین؛ سنگین است و در پیچ‌ها نه، ولی در خط راست غوغا می‌کند.",
        "mass_kg": 1390, "wheelbase_m": 2.78, "weight_distribution": 0.46,
        "drag_cd": 0.38, "frontal_area_m2": 2.15, "drivetrain_efficiency": 0.88,
        "engine": {
            "torque_curve": [[900, 240], [2200, 390], [3800, 420], [5200, 360], [6200, 270], [7000, 160]],
            "redline_rpm": 6500, "max_rpm": 7000, "idle_rpm": 850,
            "launch_rpm": 2800, "launch_window_rpm": 700
        },
        "gearbox": {"ratios": [3.00, 1.90, 1.35, 1.00, 0.80], "final_drive": 3.70, "shift_time": 0.23, "shift_precision": 0.64},
        "tires": {"grip": 0.98, "rolling_resistance": 0.016, "launch_grip": 0.95},
        "paints": ["sunset", "teal", "crimson", "ivory", "midnight"],
        "sprite": "muscle_01"
    }
}

PAINTS = {
    "sunset": {"name": "نارنجی غروب", "hex": "#e8642c"},
    "teal": {"name": "فیروزه‌ای", "hex": "#1fa6a0"},
    "crimson": {"name": "قرمز زرشکی", "hex": "#b3202e"},
    "ivory": {"name": "سفید صدفی", "hex": "#d9d2bf"},
    "midnight": {"name": "شبانه متالیک", "hex": "#26325c"}
}

# ---------------------------------------------------------------- parts
CATEGORIES = [
    ("body", "بدنه"), ("wheels_tires", "چرخ و لاستیک"), ("engine", "موتور"),
    ("intake_fuel", "هوا و سوخت"), ("turbo", "توربو"), ("cooling", "خنک‌کننده"),
    ("exhaust", "اگزوز"), ("drivetrain", "انتقال قدرت"), ("suspension", "تعلیق"),
    ("ecu", "ایسیو"), ("brakes", "ترمز"), ("cosmetics", "ظاهری")
]
CATEGORY_KEYS = {c: fa("cat_" + c, n) for c, n in CATEGORIES}
RARITY = {"common": "معمولی", "uncommon": "ارتقایافته", "rare": "کمیاب", "epic": "افسانه‌ای"}
for k, v in RARITY.items():
    fa("rarity_" + k, v)

PARTS = []
def part(pid, name, category, price, rarity, icon, mods, desc, tradeoff,
         prereq=None, conflicts=None, any_of=None, visual="", paint=""):
    fa("part_%s_name" % pid, name)
    fa("part_%s_desc" % pid, desc)
    fa("part_%s_tradeoff" % pid, tradeoff)
    p = {
        "id": pid, "name_key": "part_%s_name" % pid, "desc_key": "part_%s_desc" % pid,
        "tradeoff_key": "part_%s_tradeoff" % pid, "category": category, "price": price,
        "rarity": rarity, "icon": icon, "compatible_chassis": ["*"],
        "prerequisites": prereq or [], "conflicts": conflicts or [],
        "requires_any": any_of or [], "modifiers": mods,
        "visual_layer": visual, "paint_id": paint
    }
    PARTS.append(p)

# body
part("body_light_hood", "کاپوت سبک کربنی", "body", 460, "uncommon", "hood",
     {"mass_delta": -24, "drag_cd_delta": -0.005},
     "کاپوت فیبرکربنی جای کاپوت فولادی را می‌گیرد و وزن جلوی خودرو را کم می‌کند.",
     "۲۴ کیلو سبک‌تر و کمی آیرودینامیک‌تر، اما به گرما و ضربه حساس‌تر است.", visual="light_hood")
part("body_aero_kit", "کیت آیرودینامیک", "body", 520, "uncommon", "aero",
     {"drag_cd_delta": -0.02, "mass_delta": 7, "grip_add": 0.03},
     "لیپ جلو، رکاب و کانال‌های کناری جریان هوا را تمیز می‌کنند.",
     "مقاومت هوا را کم می‌کند، ولی ۷ کیلو وزن اضافه می‌کند.", visual="aero")
part("body_rear_wing", "بال عقب", "body", 470, "uncommon", "wing",
     {"drag_cd_delta": 0.015, "grip_add": 0.05, "launch_grip_add": 0.04, "mass_delta": 5},
     "بال عقب در سرعت بالا فشار رو به پایین ایجاد می‌کند و چسبندگی را بهبود می‌دهد.",
     "چسبندگی بیشتر در سرعت، به قیمت کمی مقاومت هوای بیشتر و ۵ کیلو وزن.", visual="wing")
# wheels & tires
part("tire_street", "لاستیک خیابانی اسپرت", "wheels_tires", 320, "common", "tire",
     {"grip_add": 0.08, "launch_grip_add": 0.04},
     "آج نرم‌تر و ترکیب سیلیکا برای چسبندگی بهتر روی آسفالت خشک.",
     "چسبندگی بهتر، بدون تغییر محسوس وزن یا مقاومت.", conflicts=["tire_semi_slick", "tire_drag_radial"])
part("tire_semi_slick", "نیمه اسلیک", "wheels_tires", 760, "rare", "tire_slick",
     {"grip_add": 0.16, "launch_grip_add": 0.08},
     "آج کم‌عمق مسابقه‌ای برای چسبندگی جدی در پیست و خط راست.",
     "چسبندگی بسیار بیشتر، اما در جادهٔ خیس یا طول عمر کم به دردسر می‌خورد.", conflicts=["tire_street", "tire_drag_radial"])
part("tire_drag_radial", "درگ رادیال", "wheels_tires", 980, "rare", "tire_drag",
     {"grip_add": 0.14, "launch_grip_add": 0.18, "drag_cd_delta": 0.008},
     "دیوارهٔ نرم و آج پهن که برای پرتاب‌های سنگین طراحی شده است.",
     "بهترین چسبندگی در پرتاب، ولی کمی مقاومت هوا را زیاد می‌کند.",
     conflicts=["tire_street", "tire_semi_slick"])
part("wheels_forged", "رینگ فورج سبک", "wheels_tires", 680, "uncommon", "wheel",
     {"rotating_mass_delta": -6, "mass_delta": -8},
     "رینگ آلیاژی فورج‌شده با وزن کم؛ هم جرم خودرو و هم جرم چرخشی را کاهش می‌دهد.",
     "۸ کیلو سبک‌تر و چرخ‌های چابک‌تر، اما گران‌تر از رینگ‌های معمولی.", visual="sport_wheels")
# engine
part("engine_cam", "میل‌سوپاپ اسپرت", "engine", 690, "uncommon", "camshaft",
     {"power_pct": 0.07, "redline_add": 250},
     "زمان‌بندی سوپاپ‌ها برای دورهای بالا بازنگری شده و نفس موتور بالاتر می‌رود.",
     "قدرت و دور موتور بیشتر در دور بالا، اما گشتاور پایین کمی کم‌رنگ می‌شود.")
part("engine_head", "سرسیلندر پورت‌شده", "engine", 860, "rare", "head",
     {"power_pct": 0.07},
     "کانال‌های هوا و خروجی سرسیلندر صیقل و گشاد شده‌اند تا جریان هوا بهتر شود.",
     "قدرت بیشتر در تمام دورها، بدون افزایش وزن.")
part("engine_pistons", "پیستون فورج", "engine", 940, "rare", "piston",
     {"power_pct": 0.02, "redline_add": 400},
     "پیستون‌های فورج‌شده و سبک که در دورهای بالا دوام می‌آورند.",
     "سقف دور موتور را بالا می‌برد و پیش‌نیاز توربوی بزرگ است.")
# intake
part("intake_cai", "فیلتر هوای سرد", "intake_fuel", 250, "common", "filter",
     {"power_pct": 0.03},
     "هوای خنک‌تر بیرون از محفظهٔ موتور را مستقیم به intake می‌رساند.",
     "افزایش کم قدرت، اما ارزان و بی‌دردسر.")
part("intake_injectors", "انژکتور پرجریان", "intake_fuel", 430, "uncommon", "injector",
     {"power_pct": 0.02},
     "انژکتورهای بزرگ‌تر سوخت کافی برای ارتقاهای بعدی را فراهم می‌کنند.",
     "پیش‌نیاز توربو؛ به‌تنهایی فقط کمی قدرت اضافه می‌کند.")
# turbo
part("turbo_small", "توربوی کوچک", "turbo", 1250, "rare", "turbo",
     {"boost_bar": 0.55, "power_pct": 0.04, "mass_delta": 14},
     "توربوی جمع‌وجور با پاسخ سریع؛ در دورهای میانی به‌خوبی پر می‌کند.",
     "افزایش چشمگیر قدرت، به قیمت ۱۴ کیلو وزن و گرمای بیشتر.", prereq=["intake_injectors"], conflicts=["turbo_big"])
part("turbo_intercooler", "اینترکولر", "turbo", 510, "uncommon", "intercooler",
     {"cooling_add": 0.35, "power_pct": 0.01},
     "هوای فشردهٔ توربو را خنک می‌کند تا هم قدرت بیشتر و هم گرمای کمتر باشد.",
     "خنک‌کاری بهتر و کمی قدرت، اما بدون توربو اثر زیادی ندارد.")
part("turbo_big", "توربوی بزرگ", "turbo", 2400, "epic", "turbo_big",
     {"boost_bar": 1.0, "power_pct": 0.06, "mass_delta": 24},
     "توربوی بزرگ با فشار بالا؛ سلاح نهایی خط راست برای موتورهای تقویت‌شده.",
     "بیشترین افزایش قدرت، به قیمت ۲۴ کیلو وزن، تأخیر بیشتر و نیاز به خنک‌کاری.",
     prereq=["engine_pistons", "intake_injectors", "intake_cai", "turbo_intercooler"], conflicts=["turbo_small"])
# cooling
part("cooling_radiator", "رادیاتور آلومینیومی", "cooling", 390, "common", "radiator",
     {"cooling_add": 0.30},
     "رادیاتور بزرگ‌تر و سبک‌تر، گرمای موتور را سریع‌تر دفع می‌کند.",
     "گرمای کمتر و دوام بیشتر در مسابقه‌های طولانی؛ قدرت مستقیم اضافه نمی‌کند.")
part("cooling_oil", "خنک‌کن روغن", "cooling", 350, "common", "oilcooler",
     {"cooling_add": 0.20},
     "روغن موتور را خنک نگه می‌دارد و از افت قدرت بر اثر گرما جلوگیری می‌کند.",
     "خنک‌کاری مکمل؛ برای توربوهای پرفشار ضروری است.")
# exhaust
part("exhaust_catback", "اگزوز کت‌بک", "exhaust", 370, "common", "exhaust",
     {"power_pct": 0.03, "mass_delta": -5},
     "لوله‌کشی آزادتر و گازهای خروجی روان‌تر؛ ۵ کیلو سبک‌تر هم می‌شود.",
     "قدرت و وزن بهتر، بدون دردسر نصب.")
part("exhaust_headers", "هدرز", "exhaust", 600, "uncommon", "headers",
     {"power_pct": 0.045},
     "منیفولد خروجی با لوله‌های هم‌طول برای تخلیهٔ سریع‌تر گازها.",
     "قدرت بیشتر در دورهای بالا؛ پیش‌نیاز توربوی بزرگ.")
part("exhaust_downpipe", "دان‌پایپ", "exhaust", 420, "uncommon", "downpipe",
     {"power_pct": 0.03},
     "لولهٔ خروجی قطورتر از توربو به اگزوز، جریان گاز را روان‌تر می‌کند.",
     "فقط با توربو معنا دارد و قدرت آن را کمی بالا می‌برد.", any_of=["turbo_small", "turbo_big"])
# drivetrain
part("drive_clutch", "کلاچ مرحله ۲", "drivetrain", 540, "uncommon", "clutch",
     {"shift_time_delta": -0.03, "launch_grip_add": 0.03},
     "کلاچ با دیسک تقویت‌شده گشتاور را بهتر به چرخ‌ها می‌رساند.",
     "تعویض دنده سریع‌تر و پرتاب تمیزتر؛ کمی سخت‌تر در ترافیک شهری.")
part("drive_shifter", "شیفتر کوتاه", "drivetrain", 230, "common", "shifter",
     {"shift_time_delta": -0.02, "shift_precision_add": 0.12},
     "مسیر دستهٔ دنده کوتاه‌تر می‌شود و تعویض دنده دقیق‌تر و سریع‌تر انجام می‌شود.",
     "کمک مستقیم به زمان تعویض دنده؛ قدرت موتور را تغییر نمی‌دهد.")
part("drive_lsd", "دیفرانسیل لغزش محدود", "drivetrain", 880, "rare", "lsd",
     {"launch_grip_add": 0.10, "grip_add": 0.04},
     "نیرو را بین دو چرخ عقب متعادل می‌کند و از هدررفتن گشتاور جلوگیری می‌کند.",
     "پرتاب و خروج از پیچ بهتر، به قیمت قیمت بالا.")
part("drive_gearbox", "گیربکس نسبت‌نزدیک", "drivetrain", 1450, "epic", "gearbox",
     {"accel_bonus_pct": 0.06, "shift_time_delta": -0.015},
     "نسبت‌های نزدیک‌تر موتور را در محدودهٔ قدرت نگه می‌دارند و شتاب را بهتر می‌کنند.",
     "شتاب بهتر در همهٔ دنده‌ها؛ گران‌ترین ارتقای انتقال قدرت.")
# suspension
part("susp_coilovers", "کویل‌اور", "suspension", 520, "uncommon", "coilover",
     {"launch_grip_add": 0.05, "grip_add": 0.03, "mass_delta": -4},
     "فنر و کمک‌فنر قابل تنظیم، وزن را بهتر روی چرخ‌های عقب نگه می‌دارد.",
     "چسبندگی و پرتاب بهتر و ۴ کیلو سبک‌تر؛ با فنر درگ هم‌زمان قابل نصب نیست.", conflicts=["susp_drag_springs"])
part("susp_drag_springs", "فنر درگ", "suspension", 360, "uncommon", "spring",
     {"launch_grip_add": 0.09, "grip_add": -0.02},
     "فنرهای جلوی نرم و عقب سخت برای انتقال کامل وزن به چرخ‌های محرک.",
     "پرتاب بسیار بهتر، اما چسبندگی کلی کمی کم می‌شود.", conflicts=["susp_coilovers"])
# ecu
part("ecu_piggyback", "ایسیو پیک‌بک", "ecu", 460, "common", "ecu",
     {"power_pct": 0.03},
     "نقشهٔ سوخت و جرقهٔ بهینه‌تر بدون دست‌زدن به سیم‌کشی اصلی.",
     "کمی قدرت بیشتر و پیش‌نیاز ایسیو مستقل.")
part("ecu_standalone", "ایسیو مستقل", "ecu", 1300, "epic", "ecu_pro",
     {"power_pct": 0.05, "shift_time_delta": -0.02},
     "کنترل کامل موتور با نقشه‌های سفارشی و برش‌گیر قابل تنظیم.",
     "قدرت بیشتر و تعویض دنده سریع‌تر؛ گران و نیازمند پیک‌بک.", prereq=["ecu_piggyback"])
part("ecu_launch", "کمک پرتاب", "ecu", 620, "rare", "launch",
     {"launch_window_pct": 0.6, "launch_grip_add": 0.03},
     "پنجرهٔ دور مناسب پرتاب را پهن‌تر می‌کند تا خطای راننده کمتر شود.",
     "پرتاب راحت‌تر و بخشنده‌تر؛ سرعت نهایی را تغییر نمی‌دهد.", prereq=["ecu_piggyback"])
# brakes
part("brake_bbk", "ترمز دیسکی بزرگ", "brakes", 940, "uncommon", "brake",
     {"rotating_mass_delta": -3, "launch_grip_add": 0.04, "shift_precision_add": 0.03},
     "دیسک‌های بزرگ‌تر و سبک‌تر با کالیپر چهارپیستونه؛ کنترل خودرو در خط شروع را بهتر می‌کند.",
     "کاهش جرم چرخشی و پرتاب کنترل‌شده‌تر؛ قدرت موتور را زیاد نمی‌کند.")
# cosmetics
part("cos_stripes", "نوار مسابقه", "cosmetics", 180, "common", "stripes",
     {}, "نوارهای دوقلوی مسابقه‌ای روی کاپوت و سقف.", "فقط ظاهر خودرو را تغییر می‌دهد.", visual="stripes")
part("cos_paint_midnight", "رنگ شبانهٔ متالیک", "cosmetics", 260, "uncommon", "paint",
     {}, "براقی متالیک آبی شبانه برای بدنه.", "فقط ظاهر خودرو را تغییر می‌دهد.", visual="paint_midnight", paint="midnight")

# ---------------------------------------------------------------- series / events / opponents
SERIES = {
    "rookie": {"id": "rookie", "order": 1, "name": "لیگ مبتدی", "desc": "اولین گام‌ها روی بام؛ رقبایی تازه‌کار با ماشین‌های ساده."},
    "street": {"id": "street", "order": 2, "name": "لیگ خیابان", "desc": "شب‌های خیابان و ماشین‌های تیون‌شده؛ اینجا دیگر خبری از رقیب ساده نیست."},
    "legend": {"id": "legend", "order": 3, "name": "لیگ افسانه‌ها", "desc": "سنگین‌وزن‌های خط راست؛ فقط برای کسانی که همه‌چیز را از صفر ساخته‌اند."}
}
for k, v in SERIES.items():
    fa("series_%s_name" % k, v["name"]); fa("series_%s_desc" % k, v["desc"])

def opp(oid, name, car_id, paint, parts, tuning, ai_desc, reaction, launch_offset, shift_frac, jitter):
    fa("opp_%s_name" % oid, name); fa("opp_%s_desc" % oid, ai_desc)
    return {
        "id": oid, "name_key": "opp_%s_name" % oid, "desc_key": "opp_%s_desc" % oid,
        "car_id": car_id, "paint": paint, "parts": parts,
        "tuning": tuning, "ai": {
            "reaction": reaction, "launch_offset": launch_offset,
            "shift_frac": shift_frac, "shift_jitter": jitter, "seed": (zlib.crc32(oid.encode("utf-8")) % 100000)
        }
    }

def T(fd=3.9, tp=1.0, boost=1.0):
    return {"final_drive": fd, "tire_pressure": tp, "boost": boost}

OPPONENTS = {}
def add_opp(*a, **kw):
    o = opp(*a, **kw); OPPONENTS[o["id"]] = o

add_opp("rookie_1", "دست‌اول", "hatch_01", "teal", ["intake_cai"], T(4.10),
        "تازه‌کار است؛ دیر واکنش نشان می‌دهد و زودتر از موعد دنده عوض می‌کند.", 0.34, -420, 0.82, 0.02)
add_opp("rookie_2", "مکانیک محله", "coupe_01", "ivory", ["tire_street"], T(3.90),
        "ماشین تمیز و دست‌نخورده‌ای دارد؛ میانه‌رو است و اشتباه کم.", 0.26, -180, 0.87, 0.015)
add_opp("rookie_3", "پسر کوچه", "hatch_01", "sunset",
        ["intake_cai", "exhaust_catback", "tire_street", "drive_shifter", "engine_cam"], T(4.10),
        "سبک و بازیگوش؛ خوب پرتاب می‌کند اما در دنده‌های بالا کم می‌آورد.", 0.20, -60, 0.90, 0.02)
add_opp("rookie_4", "قهرمان بام", "coupe_01", "crimson",
        ["tire_semi_slick", "tire_street", "intake_cai", "exhaust_catback", "engine_cam", "drive_clutch", "drive_shifter"],
        T(3.95),
        "قهرمان فعلی بام؛ پرتاب تمیز و دنده‌کاری منظمی دارد.", 0.16, 60, 0.93, 0.012)

add_opp("street_1", "شب‌گرد", "coupe_01", "midnight",
        ["tire_semi_slick", "tire_street", "intake_cai", "intake_injectors", "exhaust_catback", "exhaust_headers",
         "engine_cam", "drive_clutch", "drive_shifter", "drive_lsd", "ecu_piggyback", "susp_coilovers"],
        T(4.0),
        "واکنش سریع و دنده‌کاری دقیق؛ اگر اشتباه کنی می‌بازد.", 0.14, 140, 0.95, 0.012)
add_opp("street_2", "رعدِ نقره‌ای", "muscle_01", "ivory",
        ["tire_drag_radial", "tire_street", "intake_cai", "intake_injectors", "exhaust_catback", "exhaust_headers",
         "engine_cam", "drive_clutch", "drive_lsd", "susp_drag_springs", "ecu_piggyback", "engine_pistons"],
        T(3.80),
        "گشتاور وحشتناک در پرتاب؛ اگر چرخ‌هایش نچرخند، مهارش سخت است.", 0.18, 260, 0.92, 0.018)
add_opp("street_3", "توربوی خاکستری", "coupe_01", "teal",
        ["tire_drag_radial", "tire_street", "intake_cai", "intake_injectors", "exhaust_catback", "exhaust_headers",
         "exhaust_downpipe", "engine_cam", "engine_head", "turbo_small", "turbo_intercooler",
         "cooling_radiator", "drive_clutch", "drive_shifter", "drive_lsd", "ecu_piggyback", "susp_drag_springs"],
        T(4.05),
        "توربوی کوچک با پاسخ سریع؛ در نیمهٔ دوم مسیر تازه جان می‌گیرد.", 0.12, 100, 0.955, 0.010)
add_opp("street_4", "پادشاه خیابان", "muscle_01", "crimson",
        ["tire_drag_radial", "tire_street", "wheels_forged", "intake_cai", "intake_injectors", "exhaust_catback",
         "exhaust_headers", "exhaust_downpipe", "engine_cam", "engine_head", "engine_pistons", "turbo_small",
         "turbo_intercooler", "cooling_radiator", "cooling_oil", "drive_clutch", "drive_shifter", "drive_lsd",
         "drive_gearbox", "susp_drag_springs", "ecu_piggyback", "ecu_standalone", "ecu_launch", "body_rear_wing"],
        T(3.75),
        "پادشاه خیابان؛ پرتاب سنگین، دنده‌کاری بی‌نقص و ماشینی که برای همین شب ساخته شده.", 0.11, 120, 0.97, 0.008)

add_opp("legend_1", "افسانهٔ اول", "hatch_01", "midnight",
        ["tire_semi_slick", "tire_street", "wheels_forged", "intake_cai", "intake_injectors", "exhaust_catback",
         "exhaust_headers", "engine_cam", "engine_head", "engine_pistons", "turbo_small", "turbo_intercooler",
         "cooling_radiator", "cooling_oil", "drive_clutch", "drive_shifter", "drive_lsd", "drive_gearbox",
         "susp_coilovers", "ecu_piggyback", "ecu_standalone", "ecu_launch", "brake_bbk", "body_light_hood", "body_aero_kit"],
        T(4.25),
        "هاچ‌بک افسانه‌ای با توربوی کوچک؛ سبک، چابک و بی‌رحم.", 0.10, 60, 0.965, 0.008)
add_opp("legend_2", "دوآل بزرگ", "muscle_01", "sunset",
        ["tire_drag_radial", "tire_street", "wheels_forged", "intake_cai", "intake_injectors", "exhaust_catback",
         "exhaust_headers", "exhaust_downpipe", "engine_cam", "engine_head", "engine_pistons", "turbo_big",
         "turbo_intercooler", "cooling_radiator", "cooling_oil", "drive_clutch", "drive_shifter", "drive_lsd",
         "drive_gearbox", "susp_drag_springs", "ecu_piggyback", "ecu_standalone", "ecu_launch", "brake_bbk",
         "body_rear_wing", "body_aero_kit"],
        T(3.70),
        "ماسل‌کار توربو بزرگ؛ در پرتاب چرخ‌هایش می‌سوزند اما در انتها زمین را ترک می‌کند.", 0.13, 220, 0.94, 0.012)
add_opp("legend_3", "آخرین پیچ", "coupe_01", "ivory",
        ["tire_drag_radial", "tire_street", "wheels_forged", "intake_cai", "intake_injectors", "exhaust_catback",
         "exhaust_headers", "exhaust_downpipe", "engine_cam", "engine_head", "engine_pistons", "turbo_big",
         "turbo_intercooler", "cooling_radiator", "cooling_oil", "drive_clutch", "drive_shifter", "drive_lsd",
         "drive_gearbox", "susp_coilovers", "ecu_piggyback", "ecu_standalone", "ecu_launch", "brake_bbk",
         "body_light_hood", "body_aero_kit", "body_rear_wing"],
        T(3.95),
        "کوپهٔ کامل؛ ترکیبی از چسبندگی، قدرت و دنده‌کاری دقیق. کمترین اشتباه یعنی باخت.", 0.09, 80, 0.97, 0.006)
add_opp("legend_4", "دندهٔ آخر", "coupe_01", "crimson",
        ["tire_drag_radial", "tire_street", "wheels_forged", "intake_cai", "intake_injectors", "exhaust_catback",
         "exhaust_headers", "exhaust_downpipe", "engine_cam", "engine_head", "engine_pistons", "turbo_big",
         "turbo_intercooler", "cooling_radiator", "cooling_oil", "drive_clutch", "drive_shifter", "drive_lsd",
         "drive_gearbox", "susp_coilovers", "ecu_piggyback", "ecu_standalone", "ecu_launch", "brake_bbk",
         "body_light_hood", "body_aero_kit", "body_rear_wing", "cos_stripes"],
        T(4.10),
        "استادِ دندهٔ آخر؛ همه‌چیز را کامل دارد و تقریباً بی‌نقص می‌راند. برای شکستش باید بهترین خودت باشی.", 0.08, 30, 0.975, 0.005)

EVENTS = [
    ("rookie_01", "rookie", 1, "اولین پرتاب", "شروع از خط؛ یک درگ کوتاه ۲۰۱ متری برای گرم‌کردن دست‌ها.", 201, 0, 220, 70, 0, "rookie_1", ""),
    ("rookie_02", "rookie", 2, "نبرد کوچه", "رقیب بعدی ماشین تمیزتری دارد؛ از پرتابت استفاده کن.", 201, 0, 260, 80, 0, "rookie_2", "rookie_01"),
    ("rookie_03", "rookie", 3, "شبِ بام", "هاچ‌بک سبک و بازیگوش؛ نگذار در دنده‌های بالا جبران کند.", 402, 0, 320, 100, 0, "rookie_3", "rookie_02"),
    ("rookie_04", "rookie", 4, "قهرمان بام", "فینال لیگ مبتدی؛ قهرمان فعلی بام را کنار بزن.", 402, 0, 420, 130, 0, "rookie_4", "rookie_03"),
    ("street_01", "street", 1, "شب‌گرد", "اولین شب خیابان؛ رقیب سریع است و اشتباه نمی‌کند.", 402, 60, 440, 170, 40, "street_1", ""),
    ("street_02", "street", 2, "رعدِ نقره‌ای", "ماسل‌کار سنگین با گشتاور وحشی؛ اگر خوب پرتاب کنی، مهارش ممکن است.", 402, 70, 500, 190, 45, "street_2", "street_01"),
    ("street_03", "street", 3, "توربوی خاکستری", "توربوی کوچک در نیمهٔ دوم مسیر می‌جوشد؛ اول راه را نباز.", 402, 80, 560, 210, 50, "street_3", "street_02"),
    ("street_04", "street", 4, "پادشاه خیابان", "فینال لیگ خیابان؛ پادشاه با ماشینی کامل به میدان آمده است.", 402, 100, 700, 260, 70, "street_4", "street_03"),
    ("legend_01", "legend", 1, "افسانهٔ اول", "هاچ‌بک توربویی؛ سبک و سریع. عیبش را پیدا کن و از آن استفاده کن.", 402, 120, 760, 290, 80, "legend_1", ""),
    ("legend_02", "legend", 2, "دوآل بزرگ", "توربوی بزرگ و چسبندگی سنگین؛ در پرتاب باید دقیق باشی.", 402, 130, 840, 320, 90, "legend_2", "legend_01"),
    ("legend_03", "legend", 3, "آخرین پیچ", "کوپهٔ کامل و بی‌نقص؛ حالا نوبت توست که کامل باشی.", 804, 150, 950, 360, 100, "legend_3", "legend_02"),
    ("legend_04", "legend", 4, "دندهٔ آخر", "فینال افسانه‌ها؛ استادِ دندهٔ آخر. برای رسیدن به او باید از خودت هم جلو بزنی.", 804, 0, 1400, 500, 120, "legend_4", "legend_03"),
]

EVENT_DOCS = []
for eid, series, order, name, desc, dist, fee, win, rep, loss, oid, req in EVENTS:
    fa("event_%s_name" % eid, name); fa("event_%s_desc" % eid, desc)
    if series not in [x[0] for x in []]:
        pass
    EVENT_DOCS.append({
        "id": eid, "series": series, "order": order, "name_key": "event_%s_name" % eid,
        "desc_key": "event_%s_desc" % eid, "distance_m": dist, "entry_fee": fee,
        "reward_win": win, "reward_repeat": rep, "reward_loss": loss, "opponent": oid, "requires": req
    })

# ---------------------------------------------------------------- UI strings
UI = {
    "app_name": "دنده آخر",
    "tagline": "تعمیر کن، تیون کن، پرتاب کن.",
    "subtitle": "درگ خیابانی • ترمیم و تیونینگ عمیق",
    "credit_line": "ساختهٔ امین — \u200e@mozrd\u200e",
    "menu_race": "مسابقه", "menu_race_sub": "لیگ‌ها و رویدادها",
    "menu_garage": "گاراژ", "menu_garage_sub": "بازرسی، تعمیر و خودروها",
    "menu_shop": "قطعات", "menu_shop_sub": "خرید، نصب و ارتقا",
    "menu_tuning": "تیونینگ", "menu_tuning_sub": "تنظیم نهایی و نمودار قدرت",
    "menu_events": "قهرمانی", "menu_events_sub": "لیگ‌ها و جدول امتیاز",
    "menu_test": "مسیر آزمایشی", "menu_test_sub": "تست آزاد بدون رقیب",
    "menu_settings": "تنظیمات", "menu_about": "درباره و راهنما",
    "btn_back": "بازگشت", "btn_start": "شروع", "btn_start_race": "شروع مسابقه", "btn_retry": "دوباره",
    "btn_garage": "گاراژ", "btn_events": "رویدادها", "btn_buy": "خرید", "btn_install": "نصب",
    "btn_uninstall": "جدا کردن", "btn_repair": "تعمیر", "btn_repair_all": "تعمیر کامل",
    "btn_buy_car": "خرید خودرو", "btn_select_car": "انتخاب", "btn_use": "استفاده", "btn_save": "ذخیره و بازگشت",
    "btn_close": "بستن", "btn_confirm": "تأیید", "btn_cancel": "انصراف", "btn_claim": "دریافت جایزه",
    "btn_test_lane": "مسیر آزمایشی", "btn_reset": "پاک‌کردن پیشرفت", "btn_ok": "باشه",
    "currency": "تومان", "currency_short": "ت", "owned": "خریداری‌شده", "installed": "نصب‌شده",
    "price": "قیمت", "free": "رایگان", "locked": "قفل", "available": "آزاد", "selected": "انتخاب‌شده",
    "yes": "روشن", "no": "خاموش", "on": "روشن", "off": "خاموش", "percent": "٪",
    "garage_title": "گاراژ", "garage_cars": "خودروها", "garage_condition": "وضعیت خودرو",
    "garage_hint": "روی بخش‌های خودرو بزن تا وضعیتشان را ببینی و تعمیرشان کنی.",
    "garage_hotspot_engine": "موتور", "garage_hotspot_gearbox": "گیربکس", "garage_hotspot_tires": "لاستیک‌ها", "garage_hotspot_body": "بدنه",
    "garage_health": "سلامت", "garage_effect": "اثر بر عملکرد", "garage_repair_cost": "هزینهٔ تعمیر",
    "garage_health_full": "سالم و آماده", "garage_health_worn": "نیاز به تعمیر", "garage_health_bad": "فرسوده",
    "garage_repair_done": "خودرو تعمیر شد", "garage_not_enough": "پول کافی برای تعمیر نداری",
    "garage_bought_car": "خودروی جدید به گاراژ اضافه شد", "garage_car_locked_money": "برای خرید این خودرو پول کافی نداری",
    "garage_repair_all_cost": "هزینهٔ تعمیر کامل: {0} تومان", "garage_inspect": "بازرسی",
    "garage_before": "فعلی", "garage_after": "پس از تعمیر", "garage_paint": "رنگ بدنه", "garage_paint_midnight_locked": "با قطعهٔ رنگ شبانه باز می‌شود",
    "stat_power": "قدرت", "stat_torque": "گشتاور", "stat_weight": "وزن", "stat_grip": "چسبندگی",
    "stat_zero_hundred": "۰ تا ۱۰۰", "stat_quarter": "یک‌چهارم مایل", "stat_top_speed": "حداکثر سرعت",
    "stat_launch_rpm": "دور پرتاب", "stat_shift_time": "زمان تعویض دنده", "stat_heat": "ظرفیت خنک‌کاری",
    "unit_hp": "اسب بخار", "unit_nm": "نیوتن‌متر", "unit_kg": "کیلوگرم", "unit_sec": "ثانیه", "unit_kmh": "کیلومتر بر ساعت",
    "unit_m": "متر", "unit_rpm": "دور", "unit_bar": "بار",
    "sys_engine": "موتور", "sys_gearbox": "گیربکس", "sys_tires": "لاستیک‌ها", "sys_body": "بدنه",
    "sys_engine_effect": "افت قدرت: {0}٪", "sys_gearbox_effect": "کندی تعویض دنده: {0}٪",
    "sys_tires_effect": "افت چسبندگی: {0}٪", "sys_body_effect": "افزایش مقاومت هوا: {0}٪",
    "shop_title": "قطعات و ارتقا", "shop_hint": "دسته را انتخاب کن، قطعه را ببین و بخر یا نصب کن.",
    "shop_install_ok": "قطعه نصب شد", "shop_uninstall_ok": "قطعه جدا شد", "shop_bought": "قطعه خریداری شد",
    "shop_not_enough": "پول کافی نداری", "shop_need_prereq": "اول پیش‌نیاز را نصب کن: {0}",
    "shop_conflict": "با قطعهٔ نصب‌شدهٔ {0} سازگار نیست", "shop_other_car": "روی خودروی دیگری نصب است",
    "shop_requires_any": "به یکی از این قطعات نیاز دارد: {0}", "shop_section_stats": "تغییر عملکرد",
    "shop_section_desc": "توضیح", "shop_section_tradeoff": "معامله",
    "tuning_title": "تیونینگ", "tuning_hint": "تنظیمات را تغییر بده؛ نتیجه را زنده روی نمودار و اعداد ببین.",
    "tuning_final_drive": "نسبت دیفرانسیل نهایی", "tuning_tire_pressure": "فشار لاستیک",
    "tuning_boost": "فشار توربو", "tuning_auto_shift": "دنده‌اتوماتیک", "tuning_auto_launch": "کمک پرتاب",
    "tuning_saved": "تنظیمات ذخیره شد", "tuning_curve_power": "قدرت", "tuning_curve_torque": "گشتاور",
    "tuning_curve_title": "نمودار قدرت و گشتاور", "tuning_no_turbo": "برای تنظیم فشار توربو، اول یک توربو نصب کن.",
    "tuning_gear_ratios": "نسبت دنده‌ها", "tuning_final_short": "شتاب‌گیری سریع‌تر، سرعت نهایی کمتر",
    "tuning_final_long": "سرعت نهایی بیشتر، شتاب‌گیری آرام‌تر",
    "tuning_pressure_low": "چسبندگی بیشتر، مقاومت غلتشی بیشتر", "tuning_pressure_high": "مقاومت کمتر، چسبندگی کمتر",
    "events_title": "قهرمانی و رویدادها", "events_select": "یک رویداد را انتخاب کن",
    "events_opponent": "رقیب", "events_distance": "مسیر", "events_entry": "ورودیه", "events_reward": "جایزه",
    "events_best": "بهترین زمان تو", "events_repeat_reward": "جایزهٔ برد تکراری", "events_loss_reward": "جایزهٔ شرکت",
    "events_series_bonus": "جایزهٔ قهرمانی لیگ", "events_progress": "بردهای لیگ", "events_locked": "قفل",
    "events_locked_event": "اول رویداد قبلی را ببر", "events_locked_series": "برای باز شدن این لیگ، {0} برد در لیگ قبل لازم است",
    "events_series_claimed": "قهرمانی این لیگ را بردی!", "events_need_money": "برای ورودیه پول کافی نداری",
    "events_race_start": "آماده‌ای؟", "events_ai_traits": "ویژگی‌های رقیب", "events_not_won": "هنوز نبرده‌ای",
    "events_entry_paid": "ورودیه کسر شد: {0} تومان", "events_win": "برد", "events_lose": "باخت",
    "race_countdown": "آماده...", "race_go": "برو!", "race_gear": "دنده", "race_speed": "سرعت",
    "race_throttle": "گاز", "race_shift_up": "دنده بالاتر", "race_shift_down": "دنده پایین‌تر",
    "race_launch_zone": "محدودهٔ پرتاب", "race_launch_hint": "گاز را نگه دار تا دور در محدودهٔ سبز بیفتد؛ با سبز شدن چراغ، پرتاب کن!",
    "race_auto_shift_on": "اتوماتیک روشن", "race_auto_shift_off": "اتوماتیک خاموش", "race_auto_launch": "کمک پرتاب",
    "race_perfect": "پرتاب عالی!", "race_spin": "چرخش چرخ!", "race_bog": "خیلی زود پرتاب کردی!",
    "race_early_shift": "تعویض زودهنگام!", "race_overrev": "دور موتور بیش از حد!", "race_finish": "پایان",
    "race_vs": "در برابر", "race_reaction": "واکنش", "race_time": "زمان", "race_dist_left": "تا پایان",
    "race_test_title": "مسیر آزمایشی", "race_test_done": "تست تمام شد", "race_paused": "مسابقه متوقف شد",
    "race_resume": "ادامه", "race_quit": "خروج از مسابقه", "race_quit_confirm": "از مسابقه خارج شوی؟",
    "race_press_launch": "برای پرتاب، گاز را بده", "race_waiting": "منتظر چراغ سبز...",
    "race_hint_keys": "کیبورد: W گاز • E دنده بالا • Q دنده پایین",
    "race_launch_state": "پرتاب",
    "result_win": "بردی!", "result_lose": "باختی", "result_test": "تست کامل شد", "result_event": "نتیجهٔ مسابقه",
    "result_et": "زمان پایان", "result_opp_et": "زمان رقیب", "result_reaction": "واکنش", "result_top_speed": "سرعت نهایی",
    "result_reward": "جایزهٔ مسابقه", "result_entry": "ورودیه", "result_series_bonus": "جایزهٔ قهرمانی لیگ", "result_total": "مجموع",
    "result_new_best": "رکورد جدید شخصی!", "result_why_title": "چرا این نتیجه؟",
    "why_wheelspin": "چرخش چرخ در پرتاب: {0} ثانیه از شتاب از دست رفت. لاستیک بهتر یا پرتاب آرام‌تر کمک می‌کند.",
    "why_bog": "دور موتور در پرتاب کم بود: {0} ثانیه با موتور خفه‌شده از دست رفت. کمی گاز بیشتر بده.",
    "why_early": "تعویض زودهنگام دنده: {0} بار، مجموعاً {1} ثانیه جریمه. دور موتور را در محدودهٔ قدرت نگه دار.",
    "why_overrev": "دور موتور از حد مجاز گذشت: {0} بار، مجموعاً {1} ثانیه جریمه. زودتر دنده عوض کن.",
    "why_heat": "گرمای موتور از حد گذشت و {0}٪ از قدرت کم شد: {1} ثانیه. خنک‌کاری یا فشار توربو را کم کن.",
    "why_clean": "مسابقهٔ تمیز و بدون اشتباه! پرتاب و دنده‌هایت دقیق بودند.",
    "why_good_launch": "پرتاب عالی بود! همین‌طور ادامه بده.",
    "result_no_opponent": "در مسیر آزمایشی رقیبی نیست؛ فقط زمان خودت مهم است.",
    "result_best": "بهترین زمان این رویداد",
    "result_series_unlocked": "لیگ جدید باز شد!",
    "settings_title": "تنظیمات", "settings_hint": "تنظیمات روی دستگاه ذخیره می‌شود.",
    "settings_auto_shift": "دنده‌اتوماتیک", "settings_auto_shift_desc": "دنده‌ها در بهترین دور تعویض می‌شوند؛ برای یادگیری راحت‌تر.",
    "settings_auto_launch": "کمک پرتاب", "settings_auto_launch_desc": "در شروع مسابقه، دور موتور خودکار در محدودهٔ سبز قرار می‌گیرد.",
    "settings_left_hand": "حالت چپ‌دست", "settings_left_hand_desc": "کنترل‌های گاز و دنده به سمت چپ صفحه منتقل می‌شوند.",
    "settings_sound": "صدا", "settings_sound_desc": "افکت‌های صوتی و صدای موتور.",
    "settings_music": "موسیقی", "settings_music_desc": "موسیقی پس‌زمینهٔ آرام گاراژ و مسابقه.",
    "settings_reduce_motion": "کاهش حرکت", "settings_reduce_motion_desc": "لرزش صفحه و انیمیشن‌های اضافی کمتر می‌شوند.",
    "settings_reset": "بازنشانی پیشرفت", "settings_reset_desc": "همهٔ خودروها، قطعات و پول به حالت اولیه برمی‌گردد. این کار برگشت‌پذیر نیست.",
    "settings_reset_confirm": "مطمئنی؟ همهٔ پیشرفت پاک می‌شود.",
    "settings_reset_done": "پیشرفت بازنشانی شد", "settings_saved": "ذخیره شد",
    "about_title": "دربارهٔ دنده آخر", "about_body": "دنده آخر یک بازی آفلاین درگ از نمای جانبی است: خودروی فرسوده‌ات را در گاراژ تعمیر می‌کنی، قطعه می‌خری و نصب می‌کنی، تیون می‌کنی و در خط راست با رقبای محلی مسابقه می‌دهی. همه‌چیز آفلاین روی دستگاه تو اجرا می‌شود؛ نه حسابی لازم است، نه اینترنتی، نه تبلیغی.",
    "about_controls_title": "کنترل‌ها", "about_controls": "گاز: نوار بزرگ گاز را با انگشت بالا و پایین بکش (یا کلید W).\nدنده: دکمه‌های + و − (یا E و Q).\nدر شروع، گاز را در محدودهٔ سبز دور موتور نگه دار و با چالش سبز شدن پرتاب کن.",
    "about_tips_title": "نکته‌های تیونینگ", "about_tips": "• پرتاب دقیق مهم‌ترین بخش مسیرهای کوتاه است.\n• نسبت دیفرانسیل کوتاه‌تر شتاب را بهتر می‌کند، ولی سرعت نهایی را کم می‌کند.\n• فشار توربو را با خنک‌کاری و پیستون فورج بالا ببر.\n• وضعیت خودرو را در گاراژ بررسی و تعمیر کن؛ فرسودگی قدرت و چسبندگی را کم می‌کند.",
    "about_credits_title": "سازندگان", "about_credits": "طراحی، برنامه‌نویسی، هنر و صدا: ساختهٔ امین — \u200e@mozrd\u200e\nموتور: Godot Engine (مجوز MIT)\nقلم: Vazirmatn (مجوز SIL OFL 1.1)\nهمهٔ تصاویر و صداها با اسکریپت‌های همین مخزن تولید شده‌اند.",
    "about_version": "نسخهٔ {0}",
    "tutorial_title": "اولین بار اینجایی؟", "tutorial_body": "۱. در گاراژ خودروی فرسوده‌ات را تعمیر کن.\n۲. از فروشگاه قطعه بخر و نصب کن.\n۳. در مسیر آزمایشی تیونینگ را امتحان کن.\n۴. در لیگ مبتدی اولین مسابقه‌ات را ببر.",
    "tutorial_start": "بزن بریم", "tutorial_skip": "بعداً",
    "tutorial_step": "قدم {0} از {1}",
    "toast_saved": "ذخیره شد", "toast_save_recovered": "فایل ذخیره خراب بود؛ از نسخهٔ پشتیبان بازیابی شد",
    "toast_save_corrupt": "فایل ذخیره خراب بود؛ نسخهٔ پشتیبان هم سالم نبود. فایل خراب کنار گذاشته شد و بازی از نو شروع شد",
    "toast_save_new": "ذخیرهٔ جدید ساخته شد",
    "save_recovery_title": "بازیابی ذخیره", "save_recovery_backup": "فایل ذخیرهٔ اصلی خراب بود و از آخرین نسخهٔ پشتیبان استفاده شد. پیشرفت اخیرت ممکن است از بین رفته باشد.",
    "save_recovery_fresh": "فایل ذخیره خوانده نشد و نسخهٔ پشتیبان سالمی هم نبود. فایل خراب با نام جداگانه نگه داشته شد و بازی از نو شروع شد.",
    "error_generic": "خطایی پیش آمد", "error_data": "داده‌های بازی بارگذاری نشد",
    "test_lane_title": "مسیر آزمایشی", "test_lane_hint": "بدون رقیب، بدون جایزه؛ فقط خودت و زمانت. فرسودگی خودرو یک‌چهارم مسابقهٔ واقعی است.",
    "test_lane_start": "شروع تست", "test_lane_back": "بازگشت به تیونینگ",
    "championship": "قهرمانی", "championship_bonus": "جایزهٔ قهرمانی: {0} تومان",
    "result_to_events": "بازگشت به رویدادها", "result_to_tuning": "بازگشت به تیونینگ",
    "label_opponent": "رقیب", "label_your_car": "خودروی تو", "label_series": "لیگ", "label_event": "رویداد",
    "distance_m": "{0} متر", "not_owned": "خریداری نشده", "car_owned": "در گاراژ شما",
    "parts_installed_count": "{0} قطعه نصب‌شده", "select_car": "خودروی فعال",
    "paint_short_sunset": "نارنجی", "paint_short_teal": "فیروزه‌ای", "paint_short_crimson": "زرشکی", "paint_short_ivory": "صدفی", "paint_short_midnight": "شبانه",
    "paint_sunset": "نارنجی غروب", "paint_teal": "فیروزه‌ای", "paint_crimson": "قرمز زرشکی",
    "paint_ivory": "سفید صدفی", "paint_midnight": "شبانه متالیک",
    "menu_footer_hint": "برای شروع، «مسابقه» را بزن یا اول در گاراژ خودرو را آماده کن.",
    "no_parts_in_category": "در این دسته قطعه‌ای نیست.",
    "mod_power": "قدرت", "mod_torque": "گشتاور", "mod_weight": "وزن", "mod_grip": "چسبندگی",
    "mod_launch": "پرتاب", "mod_shift": "تعویض دنده", "mod_drag": "مقاومت هوا", "mod_cooling": "خنک‌کاری",
    "mod_boost": "فشار توربو", "mod_redline": "سقف دور", "mod_visual": "ظاهر", "mod_rotating": "جرم چرخشی",
    "mod_area": "سطح جلو", "mod_accel": "شتاب",
    "mod_precision": "دقت تعویض", "mod_window": "پنجرهٔ پرتاب", "mod_efficiency": "بازده انتقال",
    "opp_traits_reaction": "واکنش", "opp_traits_launch": "پرتاب", "opp_traits_shift": "دنده‌کاری",
    "opp_launch_good": "متعادل", "opp_launch_hot": "پرانرژی", "opp_launch_careful": "محتاط",
    "leaderboard_local": "رکوردهای تو", "best_et_label": "بهترین زمان",
    "choose_series": "انتخاب لیگ",
    "about_offline_note": "این بازی کاملاً آفلاین است؛ نه حسابی لازم دارد، نه اینترنتی، نه تبلیغی.",
    "shop_uninstall_note": "هر قطعه را می‌توانی آزادانه جدا کنی؛ پول خرید برنمی‌گردد اما قطعه در گاراژ می‌ماند و روی خودروی دیگر هم قابل نصب است.",
    "result_unlocked_series": "لیگ جدید باز شد: {0}",
    "result_series_champion": "قهرمانی {0} را بردی!",
    "result_again": "مسابقهٔ دوباره",
    "result_test_again": "تلاش دوباره",
    "result_best_event": "بهترین زمان تو در این رویداد",
    "result_points_diff": "اختلاف با رقیب",
    "result_launch": "کیفیت پرتاب",
    "result_before": "رکورد قبلی",
    "why_title": "چرا این نتیجه؟",
    "race_go_short": "برو!",
    "race_auto": "اتوماتیک",
    "race_test_hud": "تست آزاد",
    "race_quit_title": "خروج از مسابقه",
    "race_quit_body": "اگر از مسابقه خارج شوی، ورودیه برنمی‌گردد. خارج می‌شوی؟",
    "race_stay": "ادامهٔ مسابقه",
    "race_launch_perfect": "عالی",
    "race_launch_spin": "چرخش چرخ",
    "race_launch_bog": "خفه شد",
    "race_gear_up": "+",
    "race_gear_down": "−",
    "race_mps": "متر بر ثانیه",
    "title_menu": "کارگاه", "title_garage": "گاراژ", "title_shop": "قطعات و ارتقا", "title_tuning": "تیونینگ",
    "title_events": "قهرمانی", "title_result": "نتیجهٔ مسابقه", "title_settings": "تنظیمات", "title_about": "درباره و راهنما",
    "result_test_wear_note": "فرسودگی این تست یک‌چهارم مسابقهٔ واقعی است.",
    "result_first_win_note": "اولین برد این رویداد! جایزهٔ کامل ثبت شد.",
    "result_entry_paid": "قبلاً کسر شده",
    "race_quit_short": "خروج",
    "race_tach_label": "دور بر دقیقه",
    "race_manual_hint": "دنده: + بالاتر / − پایین‌تر"
}
for k, v in UI.items():
    fa(k, v)

# car names & descriptions
fa("car_coupe_01_name", CARS["coupe_01"]["name"]); fa("car_coupe_01_desc", CARS["coupe_01"]["desc"])
fa("car_hatch_01_name", CARS["hatch_01"]["name"]); fa("car_hatch_01_desc", CARS["hatch_01"]["desc"])
fa("car_muscle_01_name", CARS["muscle_01"]["name"]); fa("car_muscle_01_desc", CARS["muscle_01"]["desc"])

# inject keys into docs
for c in CARS.values():
    c["name_key"] = "car_%s_name" % c["id"]; c["desc_key"] = "car_%s_desc" % c["id"]
for s in SERIES.values():
    s["name_key"] = "series_%s_name" % s["id"]; s["desc_key"] = "series_%s_desc" % s["id"]

# ---------------------------------------------------------------- write
def write_json(path, obj):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(obj, f, ensure_ascii=False, indent=2)
        f.write("\n")

def main():
    for sub in ["cars", "parts", "opponents", "events", "balance", "localization"]:
        d = os.path.join(DATA, sub)
        if os.path.isdir(d):
            for fn in os.listdir(d):
                if fn.endswith(".json"):
                    os.remove(os.path.join(d, fn))
    write_json(os.path.join(DATA, "balance", "core.json"), BALANCE)
    write_json(os.path.join(DATA, "cars.json"), {"cars": list(CARS.values()), "paints": PAINTS})
    write_json(os.path.join(DATA, "parts.json"), {"categories": [{"id": c, "name_key": CATEGORY_KEYS[c]} for c, _ in CATEGORIES], "parts": PARTS})
    write_json(os.path.join(DATA, "opponents.json"), {"opponents": list(OPPONENTS.values())})
    write_json(os.path.join(DATA, "events.json"), {"series": [SERIES[k] for k in ["rookie", "street", "legend"]], "events": EVENT_DOCS})
    write_json(os.path.join(DATA, "localization", "fa.json"), LOC)
    print("cars", len(CARS), "parts", len(PARTS), "opponents", len(OPPONENTS), "events", len(EVENT_DOCS), "strings", len(LOC))

if __name__ == "__main__":
    main()
