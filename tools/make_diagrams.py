"""Writes the Chen-notation .drawio files for Phase 2 (R1..R15 + complete ER)."""
import os
from xml.sax.saxutils import escape

OUT = os.path.join(os.path.dirname(__file__), "..", "diagrams")

# entity -> (key, [attributes]); "~" prefix = derived, "Full_Name" is composite
ENT = {
    "USER": ("User_ID", ["Email", "Full_Name", "Password_Hash", "Registration_Date", "Account_Status"]),
    "DEMO_ACCOUNT": ("Demo_Account_ID", ["Initial_Cash", "Available_Cash", "Created_Date", "Account_Status"]),
    "STOCK": ("Stock_ID", ["Ticker_Symbol", "Company_Name", "Exchange", "Current_Price", "Price_Change_Percent", "Sector", "Active_Status"]),
    "WATCHLIST_ENTRY": ("Watchlist_Entry_ID", ["Date_Added", "Alert_Preference"]),
    "TRADE_ORDER": ("Order_ID", ["Side", "Quantity", "Execution_Price", "~Total_Value", "Ordered_At", "Order_Status", "Rejection_Reason"]),
    "HOLDING": ("Holding_ID", ["Quantity_Held", "Average_Buy_Price", "Last_Updated", "~Current_Value", "~Profit_Loss"]),
    "TRADING_PLAN": ("Plan_ID", ["Risk_Profile", "Time_Horizon", "Trading_Style", "Entry_Trigger", "Stop_Rule", "Updated_At"]),
    "AI_ADVICE": ("Advice_ID", ["Question_Text", "Response_Text", "Requested_At", "Advice_Status"]),
    "PREDICTION": ("Prediction_ID", ["Direction", "Confidence_Percent", "Rationale", "Generated_At", "Engine_Source"]),
    "BOT_ACCOUNT": ("Bot_Account_ID", ["Available_Cash", "Minimum_Confidence", "Bot_Status", "Created_At"]),
    "BOT_TRADE": ("Bot_Trade_ID", ["Side", "Quantity", "Trade_Price", "Decision_Time", "Outcome", "Log_Text"]),
    "MISSION_PROGRESS": ("Mission_Progress_ID", ["Mission_Type", "Mission_Date", "Completed_At", "XP_Awarded", "~Streak_Count"]),
}

# (no, left, verb, right, left card, right card, left (min,max), right (min,max), left total?, right total?)
REL = [
    (1, "USER", "owns", "DEMO_ACCOUNT", "1", "1", "(1,1)", "(1,1)", True, True),
    (2, "USER", "maintains", "WATCHLIST_ENTRY", "1", "N", "(0,M)", "(1,1)", False, True),
    (3, "STOCK", "appears in", "WATCHLIST_ENTRY", "1", "N", "(0,M)", "(1,1)", False, True),
    (4, "DEMO_ACCOUNT", "places", "TRADE_ORDER", "1", "N", "(0,M)", "(1,1)", False, True),
    (5, "STOCK", "is selected in", "TRADE_ORDER", "1", "N", "(0,M)", "(1,1)", False, True),
    (6, "DEMO_ACCOUNT", "holds", "HOLDING", "1", "N", "(0,M)", "(1,1)", False, True),
    (7, "STOCK", "is represented by", "HOLDING", "1", "N", "(0,M)", "(1,1)", False, True),
    (8, "USER", "defines", "TRADING_PLAN", "1", "1", "(0,1)", "(1,1)", False, True),
    (9, "USER", "requests", "AI_ADVICE", "1", "N", "(0,M)", "(1,1)", False, True),
    (10, "STOCK", "is discussed in", "AI_ADVICE", "1", "N", "(0,M)", "(1,1)", False, True),
    (11, "STOCK", "receives", "PREDICTION", "1", "N", "(0,M)", "(1,1)", False, True),
    (12, "BOT_ACCOUNT", "records", "BOT_TRADE", "1", "N", "(0,M)", "(1,1)", False, True),
    (13, "PREDICTION", "authorizes", "BOT_TRADE", "1", "N", "(0,M)", "(1,1)", False, True),
    (14, "USER", "earns", "MISSION_PROGRESS", "1", "N", "(0,M)", "(1,1)", False, True),
    (15, "USER", "operates", "BOT_ACCOUNT", "1", "1", "(0,1)", "(1,1)", False, True),
]

ENT_STYLE = "rounded=0;whiteSpace=wrap;html=1;fillColor=#dae8fc;strokeColor=#000000;fontStyle=1;fontSize=13;"
REL_STYLE = "rhombus;whiteSpace=wrap;html=1;fillColor=#ffffff;strokeColor=#000000;fontSize=12;"
ATT_STYLE = "ellipse;whiteSpace=wrap;html=1;fillColor=#ffffff;strokeColor=#000000;fontSize=11;"
LINE = "endArrow=none;html=1;strokeColor=#000000;"
DOUBLE = "shape=link;endArrow=none;html=1;strokeColor=#000000;"
TXT = "text;html=1;align=center;verticalAlign=middle;fontSize=12;"


class Page:
    def __init__(self):
        self.cells, self.n = [], 2

    def vertex(self, value, style, x, y, w, h):
        self.n += 1
        cid = f"c{self.n}"
        self.cells.append(f'<mxCell id="{cid}" value="{escape(value, {chr(34): "&quot;"})}" style="{style}" vertex="1" parent="1">'
                          f'<mxGeometry x="{x:.0f}" y="{y:.0f}" width="{w}" height="{h}" as="geometry"/></mxCell>')
        return cid

    def edge(self, a, b, style=LINE):
        self.n += 1
        self.cells.append(f'<mxCell id="c{self.n}" style="{style}" edge="1" parent="1" source="{a}" target="{b}">'
                          f'<mxGeometry relative="1" as="geometry"/></mxCell>')

    def xml(self, name):
        body = "".join(self.cells)
        return (f'<mxfile host="drawio"><diagram name="{name}" id="{name}"><mxGraphModel grid="1" gridSize="10" page="0">'
                f'<root><mxCell id="0"/><mxCell id="1" parent="0"/>{body}</root></mxGraphModel></diagram></mxfile>')


def individual(r):
    """Compact: key oval above each entity, entities either side of the diamond."""
    no, a, verb, b, ca, cb, ma, mb, ta, tb = r
    p = Page()
    y = 88
    ea = p.vertex(a, ENT_STYLE + "fontSize=15;", 0, y - 28, 190, 56)
    d = p.vertex(verb, REL_STYLE + "fontSize=13;", 300, y - 40, 150, 80)
    eb = p.vertex(b, ENT_STYLE + "fontSize=15;", 560, y - 28, 190, 56)
    for ent, eid, x in ((a, ea, 0), (b, eb, 560)):
        k = p.vertex(ENT[ent][0], ATT_STYLE + "fontStyle=4;fontSize=13;", x + 5, 0, 180, 34)
        p.edge(eid, k)
    p.edge(ea, d, DOUBLE if ta else LINE)
    p.edge(d, eb, DOUBLE if tb else LINE)
    p.vertex(ca, TXT + "fontStyle=1;fontSize=15;", 200, y - 26, 20, 20)
    p.vertex(ma, TXT + "fontSize=13;", 195, y + 6, 50, 20)
    p.vertex(cb, TXT + "fontStyle=1;", 532, y - 26, 20, 20)
    p.vertex(mb, TXT + "fontSize=13;", 505, y + 6, 50, 20)
    return p.xml(f"R{no}")


def edge_label_pos(ex, ey, hw, hh, tx, ty, out=20, side=15):
    """Point just outside the entity box on the line towards (tx, ty), nudged sideways."""
    vx, vy = tx - ex, ty - ey
    n = (vx * vx + vy * vy) ** 0.5
    vx, vy = vx / n, vy / n
    t = min(hw / abs(vx) if vx else 1e9, hh / abs(vy) if vy else 1e9)
    return ex + vx * (t + out) - vy * side, ey + vy * (t + out) + vx * side


# complete ER: entity centres, key-oval offset, diamond centres
POS = {
    "TRADING_PLAN": (180, 120), "DEMO_ACCOUNT": (620, 120), "TRADE_ORDER": (1180, 120),
    "WATCHLIST_ENTRY": (620, 420), "HOLDING": (900, 280), "STOCK": (1180, 520), "PREDICTION": (1640, 520),
    "USER": (180, 520), "AI_ADVICE": (620, 640),
    "MISSION_PROGRESS": (180, 920), "BOT_ACCOUNT": (620, 920), "BOT_TRADE": (1640, 920),
}
KEY_OFF = {
    "TRADING_PLAN": (0, -75), "DEMO_ACCOUNT": (0, -75), "TRADE_ORDER": (0, -75), "WATCHLIST_ENTRY": (-10, -70),
    "HOLDING": (130, -55), "STOCK": (150, 70), "PREDICTION": (0, -75), "USER": (-120, 75),
    "AI_ADVICE": (0, 75), "MISSION_PROGRESS": (0, 75), "BOT_ACCOUNT": (0, 75), "BOT_TRADE": (0, 75),
}
DIA = {
    1: (400, 320), 2: (400, 470), 3: (900, 470), 4: (900, 120), 5: (1180, 320), 6: (760, 200), 7: (1040, 400),
    8: (180, 320), 9: (400, 580), 10: (900, 580), 11: (1410, 520), 12: (1130, 920), 13: (1640, 720),
    14: (180, 720), 15: (400, 720),
}


def complete():
    p = Page()
    ids = {}
    S = 0.85  # squeeze the layout so text stays readable on a landscape page
    pos = {e: (x * S, y * S) for e, (x, y) in POS.items()}
    hw, hh = 95, 28
    for e, (x, y) in pos.items():
        ids[e] = p.vertex(e, ENT_STYLE + "fontSize=15;", x - hw, y - hh, 2 * hw, 2 * hh)
        kx, ky = KEY_OFF[e]
        k = p.vertex(ENT[e][0], ATT_STYLE + "fontStyle=4;fontSize=13;", x + kx - 90, y + ky - 18, 180, 36)
        p.edge(ids[e], k)
    for no, a, verb, b, ca, cb, ma, mb, ta, tb in REL:
        x, y = DIA[no][0] * S, DIA[no][1] * S
        d = p.vertex(verb, REL_STYLE + "fontSize=13;", x - 68, y - 36, 136, 72)
        p.edge(ids[a], d, DOUBLE if ta else LINE)
        p.edge(d, ids[b], DOUBLE if tb else LINE)
        for e, c in ((a, ca), (b, cb)):
            lx, ly = edge_label_pos(*pos[e], hw, hh, x, y)
            p.vertex(c, TXT + "fontStyle=1;fontSize=14;", lx - 10, ly - 10, 20, 20)
    return p.xml("Complete ER")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for r in REL:
        with open(os.path.join(OUT, f"R{r[0]:02d}.drawio"), "w", encoding="utf-8") as f:
            f.write(individual(r))
    with open(os.path.join(OUT, "complete_er.drawio"), "w", encoding="utf-8") as f:
        f.write(complete())
    print("wrote", len(REL) + 1, "files to", os.path.abspath(OUT))
