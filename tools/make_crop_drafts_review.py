# Builds docs/reviews/crops_drafts_review.xlsx: python3 tools/make_crop_drafts_review.py data docs/reviews/crops_drafts_review.xlsx
import csv, sys
from collections import defaultdict
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.worksheet.datavalidation import DataValidation
from openpyxl.formatting.rule import FormulaRule

D = sys.argv[1]; OUT = sys.argv[2]
def rows(f): return list(csv.DictReader(open(f"{D}/{f}", encoding="utf-8")))
crops = rows("crops.csv")
drafts = [c for c in crops if c["status"] == "draft"]
def ids(f): return {r["crop_id"] for r in rows(f)}
req, water, stages, kcm, nut, pests, prod = (ids(f) for f in [
    "crop_requirements.csv", "crop_water_params.csv", "crop_stages.csv", "crop_kc_monthly.csv",
    "crop_nutrient_uptake.csv", "crop_pests.csv", "omani_crop_production.csv"])
srcs = {s["id"]: s["title"] for s in rows("sources.csv")}

G = {}
def grp(name, items):
    for i in items.split(): G[i] = name
grp("خضروات", "broccoli parsley rocket parsnip artichoke lettuce rhubarb cress spinach fennel jerusalem_artichoke radish cardoon leek celery celeriac kale brussels_sprouts cabbage chinese_cabbage asparagus chicory endive salsify red_beet turnip rutabaga sweet_potato chayote squash")
grp("قرعيات", "pumpkin bitter_gourd gourd pumpkin_fodder")
grp("بقوليات", "soybean chickpea lentil beans pea pigeon_pea lupine vetch groundnut sesbania")
grp("حبوب", "corn rice barley oats rye durum_wheat spelt_wheat quinoa tef buckwheat bajra finger_millet foxtail_millet proso_millet japanese_millet ryegrass")
grp("أعلاف وأعشاب رعوية", "egyptian_clover clover_fodder buffel_grass napier_grass guinea_grass lemon_grass orchard_grass redtop timothy sainfoin lespedeza trefoil leucaena old_man_saltbush sunflower_fodder sugarcane_fodder cabbage_fodder drumstick_tree")
grp("فاكهة ومكسرات", "orange lemon bitter_orange bergamot pomelo grapefruit clementine fig guava strawberry apple quince pineapple litchi jackfruit breadfruit tamarind carob christs_thorn_jujube jujube mulberry plantain olive oil_palm cashew_nuts filbert macadamia queensland_nut brazil_nut argan jojoba")
grp("توابل وعطرية وطبية", "basil mint thyme oregano rosemary sage chamomile lavender coriander cumin anise black_cumin ginger cardamom cinnamon clove black_pepper vanilla allspice mace roselle stevia liquorice aloe_vera neem")
grp("درنات", "cassava yam edo cocoyam arrowroot arracha")
grp("أشجار زينة وبيئة", "ghaf flamboyant buttonwood")

# Suggested priority. "high" only where NCSI production statistics list the crop
# (a source); "medium" is my suggestion for crops known in Omani farming; the rest low.
MED = set("olive orange lemon grapefruit bitter_orange guava christs_thorn_jujube ghaf mulberry strawberry lettuce spinach parsley coriander mint rocket sweet_potato pumpkin gourd bitter_gourd groundnut chickpea drumstick_tree aloe_vera neem buttonwood flamboyant buffel_grass old_man_saltbush napier_grass bajra roselle basil fennel celery leek broccoli red_beet turnip tamarind quinoa lemon_grass jujube pomelo clementine egyptian_clover".split())
def prio(i):
    if i in prod: return "عالية"
    if i in MED: return "متوسطة"
    return "منخفضة"
order = {"عالية": 0, "متوسطة": 1, "منخفضة": 2}
missing = [c["id"] for c in drafts if c["id"] not in G]
assert not missing, missing
drafts.sort(key=lambda c: (order[prio(c["id"])], list(dict.fromkeys(G.values())).index(G[c["id"]]), c["name_ar"]))

AR = Font(name="Arial", size=11); B = Font(name="Arial", size=11, bold=True)
H = Font(name="Arial", size=11, bold=True, color="FFFFFF")
HF = PatternFill("solid", fgColor="2E6B3F"); YF = PatternFill("solid", fgColor="FFF59D")
thin = Side(style="thin", color="BBBBBB"); BR = Border(left=thin, right=thin, top=thin, bottom=thin)
WR = Alignment(wrap_text=True, vertical="top", horizontal="right")
CT = Alignment(horizontal="center", vertical="top")

wb = Workbook()
# --- Sheet 1: instructions
ws = wb.active; ws.title = "اقرأ أولاً"; ws.sheet_view.rightToLeft = True
lines = [
    ("مراجعة المحاصيل المسودة — مزارع عُمان", B),
    ("تاريخ الملف: 16 ديسمبر 2026. في التطبيق 175 محصولاً: 32 منشوراً يراه المزارع، و143 مسودة مخفية حتى تقرر.", AR),
    ("", AR),
    ("ماذا تفعل:", B),
    ("1. افتح ورقة «المسودات». الخلايا الصفراء فقط لك: «قرارك» و«ملاحظاتك».", AR),
    ("2. في «قرارك» اختر من القائمة: انشر / احذف / لاحقاً.", AR),
    ("   • انشر = يظهر للمزارع بعد أن أكمل بياناته الناقصة من مصادر علمية (لن أخمّن أي رقم).", AR),
    ("   • احذف = لا يُزرع في عُمان أو لا يفيد المزارع؛ يُزال من التطبيق.", AR),
    ("   • لاحقاً = يبقى مسودة مخفية.", AR),
    ("3. مثال: صف «زيتون»: قرارك = انشر، ملاحظاتك = يُزرع في الجبل الأخضر.", AR),
    ("4. الأولوية المقترحة: «عالية» = موجود في إحصاءات الإنتاج الزراعي للمركز الوطني للإحصاء والمعلومات (الكتاب الإحصائي 2026، جدول 5-2). «متوسطة» = اقتراحي لأنه معروف في الزراعة العُمانية، يحتاج تأكيدك. «منخفضة» = الباقي، وأغلبه محاصيل باردة أو استوائية رطبة.", AR),
    ("5. أعمدة «جاهز؟» تبيّن أي بيانات موجودة الآن لكل محصول (✓) وأيها ناقص (✗). الناقص يُكمَل بعد قرار «انشر».", AR),
    ("6. ورقة «مقترح للإضافة»: محاصيل عُمانية غير موجودة في التطبيق أصلاً. اختر «أضف» لما تريده.", AR),
    ("7. ورقة «الملخص» تعدّ قراراتك تلقائياً. أرسل لي الملف بعد التعبئة وأطبّقه.", AR),
    ("", AR),
    ("معنى أعمدة البيانات:", B),
    ("المتطلبات = الحرارة والحموضة والملوحة والقوام (للملاءمة). الماء = عمق الجذور ونسبة الاستنزاف (للري). المراحل = مراحل النمو ومعاملها (لجدول الري). التسميد = احتياج العناصر. الآفات = ربط بمكتبة الآفات. إنتاج عُمان = إحصاءات المساحة والإنتاج.", AR),
]
for r, (t, f) in enumerate(lines, 1):
    c = ws.cell(r, 1, t); c.font = f; c.alignment = Alignment(wrap_text=True, vertical="top", horizontal="right")
ws.cell(1, 1).font = Font(name="Arial", size=14, bold=True)
ws.column_dimensions["A"].width = 120

# --- Sheet 2: drafts
ws = wb.create_sheet("المسودات"); ws.sheet_view.rightToLeft = True
hdr = ["#", "المعرّف", "الاسم العربي", "English", "الاسم العلمي", "المجموعة", "الأولوية المقترحة",
       "جاهز؟ المتطلبات", "جاهز؟ الماء", "جاهز؟ المراحل", "جاهز؟ التسميد", "جاهز؟ الآفات", "إنتاج عُمان",
       "مصدر البيانات", "قرارك", "ملاحظاتك"]
widths = [5, 20, 26, 28, 24, 18, 14, 12, 10, 10, 10, 10, 10, 40, 12, 40]
for i, (h, w) in enumerate(zip(hdr, widths), 1):
    c = ws.cell(1, i, h); c.font = H; c.fill = HF; c.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True); c.border = BR
    ws.column_dimensions[c.column_letter].width = w
ws.row_dimensions[1].height = 32
yes = lambda s, i: "✓" if i in s else "✗"
for r, c in enumerate(drafts, 2):
    i = c["id"]
    vals = [r - 1, i, c["name_ar"], c["name_en"], c["scientific_name"], G[i], prio(i),
            yes(req, i), yes(water, i), yes(stages | kcm, i), yes(nut, i), yes(pests, i), yes(prod, i),
            srcs.get(c["source_id"], c["source_id"]), None, None]
    for k, v in enumerate(vals, 1):
        cell = ws.cell(r, k, v); cell.font = AR; cell.border = BR
        cell.alignment = CT if 8 <= k <= 13 or k in (1, 7) else WR
    ws.cell(r, 15).fill = YF; ws.cell(r, 16).fill = YF
    ws.cell(r, 2).alignment = Alignment(horizontal="left", vertical="top")
last = len(drafts) + 1
dv = DataValidation(type="list", formula1='"انشر,احذف,لاحقاً"', allow_blank=True)
dv.error = "اختر من القائمة: انشر أو احذف أو لاحقاً"; dv.errorTitle = "قيمة غير صحيحة"
ws.add_data_validation(dv); dv.add(f"O2:O{last}")
ws.freeze_panes = "D2"; ws.auto_filter.ref = f"A1:P{last}"
ws.conditional_formatting.add(f"O2:O{last}", FormulaRule(formula=['$O2="انشر"'], fill=PatternFill("solid", fgColor="C8E6C9")))
ws.conditional_formatting.add(f"O2:O{last}", FormulaRule(formula=['$O2="احذف"'], fill=PatternFill("solid", fgColor="FFCDD2")))
for col in "HIJKLM":
    ws.conditional_formatting.add(f"{col}2:{col}{last}", FormulaRule(formula=[f'${col}2="✗"'], font=Font(name="Arial", color="C62828")))

# --- Sheet 3: suggested additions (my suggestions, no data yet)
ws3 = wb.create_sheet("مقترح للإضافة"); ws3.sheet_view.rightToLeft = True
h3 = ["الاسم العربي", "English", "لماذا أقترحه (اقتراح يحتاج تأكيدك)", "قرارك", "ملاحظاتك"]
for i, (h, w) in enumerate(zip(h3, [20, 20, 60, 12, 40]), 1):
    c = ws3.cell(1, i, h); c.font = H; c.fill = HF; c.border = BR; c.alignment = Alignment(horizontal="center", wrap_text=True)
    ws3.column_dimensions[c.column_letter].width = w
sugg = [
    ("قرنبيط", "Cauliflower", "خضار شتوية شائعة في الباطنة والداخلية"),
    ("خوخ", "Peach", "يُزرع في المرتفعات (الجبل الأخضر)"),
    ("مشمش", "Apricot", "يُزرع في المرتفعات (الجبل الأخضر)"),
    ("لوز", "Almond", "يُزرع في المرتفعات"),
    ("سمسم", "Sesame", "محصول صيفي تقليدي يتحمل الحرارة"),
    ("شبت", "Dill", "ورقيات تُباع في الأسواق المحلية"),
    ("ذرة سكرية", "Sweet corn", "تُزرع للاستهلاك الطازج"),
    ("حشيشة السودان", "Sudan grass", "علف صيفي يتحمل الحرارة"),
]
for r, s in enumerate(sugg, 2):
    for k, v in enumerate(s, 1):
        c = ws3.cell(r, k, v); c.font = AR; c.border = BR; c.alignment = WR
    for k in (4, 5): ws3.cell(r, k).fill = YF; ws3.cell(r, k).border = BR
dv3 = DataValidation(type="list", formula1='"أضف,لا"', allow_blank=True); ws3.add_data_validation(dv3); dv3.add(f"D2:D{len(sugg)+1}")
ws3.cell(len(sugg) + 3, 1, "هذه اقتراحات من خبرتي العامة، ليست من مصدر رسمي. أضيف أي محصول تختاره ببيانات من الفاو أو EcoCrop مع مصدرها.").font = Font(name="Arial", italic=True, color="666666")

# --- Sheet 4: summary (formulas)
ws4 = wb.create_sheet("الملخص"); ws4.sheet_view.rightToLeft = True
ws4.column_dimensions["A"].width = 34; ws4.column_dimensions["B"].width = 12
rng = f"'المسودات'!$O$2:$O${last}"
items = [("المسودات كلها", f"=COUNTA('المسودات'!$B$2:$B${last})"),
         ("انشر", f'=COUNTIF({rng},"انشر")'), ("احذف", f'=COUNTIF({rng},"احذف")'),
         ("لاحقاً", f'=COUNTIF({rng},"لاحقاً")'), ("لم تُقرَّر بعد", "=B2-B3-B4-B5"),
         ("أولوية عالية لم تُقرَّر", f"=COUNTIFS('المسودات'!$G$2:$G${last},\"عالية\",{rng},\"\")"),
         ("محاصيل تريد إضافتها", f"=COUNTIF('مقترح للإضافة'!$D$2:$D${len(sugg)+1},\"أضف\")")]
ws4.cell(1, 1, "البند").font = H; ws4.cell(1, 1).fill = HF; ws4.cell(1, 2, "العدد").font = H; ws4.cell(1, 2).fill = HF
for r, (a, f) in enumerate(items, 2):
    ws4.cell(r, 1, a).font = AR; c = ws4.cell(r, 2, f); c.font = AR; c.number_format = "0"; c.alignment = CT
wb.save(OUT)
from collections import Counter
print(len(drafts), Counter(prio(c["id"]) for c in drafts))
