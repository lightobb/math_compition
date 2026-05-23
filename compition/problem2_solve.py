"""
问题二：无随机扰动下的多目标景点优选与基准行程设计
MILP + 详细时间轴生成 | 修复全部7个问题
"""
import pulp
from collections import defaultdict

# ========================== 景点数据 ==========================
spots_info = {
    'A1': {'name': '古城老街', 'type': '人文古迹', 'like': 8.6, 'min_h': 2.0, 'comf_h': 3.5,
           'open': (8.0, 17.5), 'open_str': '8:00-17:30'},
    'A2': {'name': '海洋乐园', 'type': '主题游乐', 'like': 9.2, 'min_h': 3.0, 'comf_h': 5.0,
           'open': (9.0, 18.0), 'open_str': '9:00-18:00'},
    'A3': {'name': '滨海浴场', 'type': '休闲度假', 'like': 7.5, 'min_h': 1.0, 'comf_h': 3.0,
           'open': (7.0, 21.0), 'open_str': '全天'},
    'A4': {'name': '森林公园', 'type': '自然山林', 'like': 8.0, 'min_h': 3.5, 'comf_h': 4.5,
           'open': (8.0, 17.0), 'open_str': '8:00-17:00'},
    'A5': {'name': '民俗古村', 'type': '人文乡村', 'like': 7.2, 'min_h': 2.0, 'comf_h': 3.0,
           'open': (8.0, 17.5), 'open_str': '8:00-17:30'},
    'A6': {'name': '山野溪谷', 'type': '自然徒步', 'like': 7.8, 'min_h': 3.0, 'comf_h': 4.0,
           'open': (8.0, 17.0), 'open_str': '8:00-17:00'},
    'A7': {'name': '环湖湿地', 'type': '生态休闲', 'like': 6.8, 'min_h': 1.5, 'comf_h': 2.5,
           'open': (7.0, 21.0), 'open_str': '全天'},
    'A8': {'name': '亲子农庄', 'type': '亲子休闲', 'like': 8.3, 'min_h': 2.0, 'comf_h': 3.0,
           'open': (9.0, 18.0), 'open_str': '9:00-18:00'},
    'A9': {'name': '山地观景台', 'type': '自然观景', 'like': 7.0, 'min_h': 1.5, 'comf_h': 2.5,
           'open': (8.0, 17.5), 'open_str': '8:00-17:30'},
    'A10': {'name': '文创小镇', 'type': '人文休闲', 'like': 7.6, 'min_h': 2.0, 'comf_h': 3.0,
            'open': (9.0, 20.0), 'open_str': '9:00-20:00'},
}

# ==================== 真实车程矩阵（附录表2） ====================
locs = ['Hotel', 'A1', 'A2', 'A3', 'A4', 'A5', 'A6', 'A7', 'A8', 'A9', 'A10']
D_raw = [
    [0.0, 0.5, 0.8, 0.3, 1.5, 0.6, 1.2, 0.4, 0.7, 1.0, 0.5],
    [0.5, 0.0, 0.4, 0.6, 1.2, 0.3, 1.0, 0.5, 0.3, 0.8, 0.2],
    [0.8, 0.4, 0.0, 0.5, 1.0, 0.6, 0.9, 0.7, 0.2, 0.6, 0.3],
    [0.3, 0.6, 0.5, 0.0, 1.3, 0.8, 1.4, 0.2, 0.6, 1.1, 0.5],
    [1.5, 1.2, 1.0, 1.3, 0.0, 1.0, 0.4, 1.4, 0.9, 0.3, 1.1],
    [0.6, 0.3, 0.6, 0.8, 1.0, 0.0, 0.8, 0.7, 0.5, 0.7, 0.4],
    [1.2, 1.0, 0.9, 1.4, 0.4, 0.8, 0.0, 1.3, 0.8, 0.5, 0.9],
    [0.4, 0.5, 0.7, 0.2, 1.4, 0.7, 1.3, 0.0, 0.6, 1.0, 0.4],
    [0.7, 0.3, 0.2, 0.6, 0.9, 0.5, 0.8, 0.6, 0.0, 0.5, 0.3],
    [1.0, 0.8, 0.6, 1.1, 0.3, 0.7, 0.5, 1.0, 0.5, 0.0, 0.7],
    [0.5, 0.2, 0.3, 0.5, 1.1, 0.4, 0.9, 0.4, 0.3, 0.7, 0.0],
]
D = {locs[i]: {locs[j]: D_raw[i][j] for j in range(11)} for i in range(11)}

# ====================== 模型参数 ======================
W_LIKE   = 1/3      # 归一化后等权：三个维度同等重要
W_TRAVEL = 1/3
W_BAL    = 1/3
DAY_NUM  = 5
MAX_DAILY = 2
MIN_SEL  = 5
MAX_SEL  = 8
HOME_HOTEL = 4.0       # 家↔酒店固定车程
CHECK_TIME = 0.5       # 入住/退房耗时
FIXED_DAILY = 3.5      # 早餐1.5 + 午餐1.0 + 晚餐1.0

# 归一化常量（消除子目标量纲差异）
LIKES = [spots_info[s]['like'] for s in spots_info]
NORM_L_MIN = sum(sorted(LIKES)[:5])           # 最低5个喜好度之和 = 36.1
NORM_L_MAX = sum(sorted(LIKES, reverse=True)[:8])  # 最高8个喜好度之和 = 64.2
NORM_T_MAX = 15.0   # 通勤保守上界 (≈5天×3h)
NORM_B_MAX = 10.0   # 均衡偏差保守上界

# 每日可用时间 (travel+visit 上限)
# Day1: 14h - 家→酒店4h - 入住0.5h - 固定3.5h = 6.0h
# Day2-4: 14h - 3.5h = 10.5h
# Day5: 14h - 退房0.5h - 酒店→家4h - 固定3.5h = 6.0h
DAY_LIMIT = {1: 6.0, 2: 10.5, 3: 10.5, 4: 10.5, 5: 6.0}

# ====================== MILP 模型 ======================
def build_and_solve():
    model = pulp.LpProblem("TripPlan_Q2", pulp.LpMaximize)
    spots = list(spots_info.keys())
    days  = list(range(1, DAY_NUM + 1))

    # --- 决策变量 ---
    x = pulp.LpVariable.dicts("x", spots, cat='Binary')           # 景点是否选中
    y = pulp.LpVariable.dicts("y", [(s,d) for s in spots for d in days], cat='Binary')  # 景点s是否在第d天
    z = pulp.LpVariable.dicts("z", [(s1,s2,d) for s1 in spots for s2 in spots
                                     for d in days if s1 < s2], cat='Binary')  # s1和s2同一天
    day_travel = pulp.LpVariable.dicts("T", days, lowBound=0)     # 每日通勤
    day_visit  = pulp.LpVariable.dicts("V", days, lowBound=0)     # 每日游览
    travel_dev = pulp.LpVariable.dicts("dev", days, lowBound=0)   # 通勤偏差

    # --- 目标函数 (min-max 归一化消除量纲) ---
    total_like   = pulp.lpSum(spots_info[s]['like'] * x[s] for s in spots)
    total_travel = pulp.lpSum(day_travel[d] for d in days)
    avg_travel   = total_travel / DAY_NUM
    bal_penalty  = pulp.lpSum(travel_dev[d] for d in days)

    norm_like   = (total_like - NORM_L_MIN) / (NORM_L_MAX - NORM_L_MIN)
    norm_travel = total_travel / NORM_T_MAX
    norm_bal    = bal_penalty / NORM_B_MAX
    model += W_LIKE * norm_like - W_TRAVEL * norm_travel - W_BAL * norm_bal

    # --- 约束 ---
    # 选中数量
    model += pulp.lpSum(x[s] for s in spots) >= MIN_SEL
    model += pulp.lpSum(x[s] for s in spots) <= MAX_SEL

    # 每个选中景点恰好分配一天
    for s in spots:
        model += pulp.lpSum(y[(s,d)] for d in days) == x[s]

    # 每天最多2个景点
    for d in days:
        model += pulp.lpSum(y[(s,d)] for s in spots) <= MAX_DAILY

    # 每日游览时长
    for d in days:
        model += day_visit[d] == pulp.lpSum(spots_info[s]['comf_h'] * y[(s,d)] for s in spots)

    # ---- 通勤时间（修复问题2+3） ----
    for d in days:
        # 酒店→各景点 (出境)
        hotel_out = pulp.lpSum(D['Hotel'][s] * y[(s,d)] for s in spots)

        # 景点间通勤
        inter = pulp.lpSum(D[s1][s2] * z[(s1,s2,d)]
                           for s1 in spots for s2 in spots if s1 < s2)

        # 返程修正：单景点日需额外加 d(H,s)，双景点日已被 hotel_out 覆盖
        # return_extra = hotel_out - sum_{pairs}(d(H,s1)+d(H,s2))*z
        #  单景点: d(H,s) - 0 = d(H,s)  ✓ (加回返程)
        #  双景点: (d(H,s1)+d(H,s2)) - (d(H,s1)+d(H,s2)) = 0  ✓ (已正确)
        return_extra = hotel_out - pulp.lpSum(
            (D['Hotel'][s1] + D['Hotel'][s2]) * z[(s1,s2,d)]
            for s1 in spots for s2 in spots if s1 < s2
        )

        model += day_travel[d] == hotel_out + inter + return_extra

    # z = y1 * y2 线性化
    for d in days:
        for s1 in spots:
            for s2 in spots:
                if s1 < s2:
                    model += z[(s1,s2,d)] <= y[(s1,d)]
                    model += z[(s1,s2,d)] <= y[(s2,d)]
                    model += z[(s1,s2,d)] >= y[(s1,d)] + y[(s2,d)] - 1

    # 通勤均衡偏差
    for d in days:
        model += travel_dev[d] >= day_travel[d] - avg_travel
        model += travel_dev[d] >= avg_travel - day_travel[d]

    # 每日时间约束（修复问题6+7: Day1和Day5限额更紧）
    for d in days:
        model += FIXED_DAILY + day_travel[d] + day_visit[d] <= 14.0  # 通用上限
        model += day_travel[d] + day_visit[d] <= DAY_LIMIT[d]         # 排除特殊车程后

    # 求解
    solver = pulp.PULP_CBC_CMD(msg=0, timeLimit=60)
    model.solve(solver)

    if pulp.LpStatus[model.status] != 'Optimal':
        print(f"状态: {pulp.LpStatus[model.status]}")
        return None

    # 提取结果
    sel  = [s for s in spots if x[s].varValue > 0.5]
    plan = {d: [s for s in spots if y[(s,d)].varValue > 0.5] for d in days}

    # 通勤+游览统计
    t_travel = sum(day_travel[d].varValue for d in days)
    t_visit  = sum(day_visit[d].varValue for d in days)
    t_like   = sum(spots_info[s]['like'] for s in sel)

    return {
        'obj': pulp.value(model.objective), 'sel': sel, 'plan': plan,
        'travel': t_travel, 'visit': t_visit, 'like': t_like
    }


# ====================== 时间轴生成 (修复问题4+5+6+7) ======================
def hm(h):
    """浮点小时 → HH:MM"""
    hh, mm = int(h), int((h - int(h)) * 60 + 0.5)
    return f"{hh:02d}:{mm:02d}"

def generate_timeline(plan):
    """对 MILP 结果生成精确时序，含开放时间检查和 Day1/Day5 特殊处理"""
    tl = {}

    for d in range(1, 6):
        st = plan[d]
        if not st:
            tl[d] = [("全天休整、自由活动", "—", "")]
            continue

        ev = []
        # ---- Day 1 特殊处理 (修复6) ----
        if d == 1:
            ev.append(("起床、早餐、整装", f"{hm(7.0)}-{hm(8.5)}", "1.5h（家）"))
            ev.append(("家→市区酒店（高速）", f"{hm(8.5)}-{hm(12.5)}", f"4.0h"))
            ev.append(("酒店入住", f"{hm(12.5)}-{hm(13.0)}", "0.5h"))
            now = 13.0
            ev.append(("酒店出发", hm(now), ""))
        elif d == 5:
            # ---- Day 5 特殊处理 (修复7) ----
            ev.append(("起床、早餐、整装", f"{hm(7.0)}-{hm(8.5)}", "1.5h"))
            now = 8.5
            ev.append(("酒店出发（携带行李）", hm(now), ""))
        else:
            # ---- Day 2-4 ----
            ev.append(("起床、早餐、整装", f"{hm(7.0)}-{hm(8.5)}", "1.5h"))
            now = 8.5
            ev.append(("酒店出发", hm(now), ""))

        lunch_done = False

        for idx, s in enumerate(st):
            info = spots_info[s]
            # 行车
            fr = 'Hotel' if idx == 0 else st[idx-1]
            drv = D[fr][s]
            arr = now + drv

            # 开放时间检查 (修复4)
            op_s, op_e = info['open']
            if arr < op_s:
                ev.append((f"等待{s}开门", f"{hm(arr)}-{hm(op_s)}", f"等待{op_s-arr:.1f}h"))
                arr = op_s

            ev.append((f"→ {s} {info['name']}", f"{hm(now)}-{hm(arr)}", f"车程{drv:.1f}h"))

            # 游览
            vh = info['comf_h']
            v_end = arr + vh

            # 午餐：游览跨越午餐时段（11:00-14:00）自动插入
            if not lunch_done and arr < 14.0 and v_end > 11.0:
                l_start = max(arr + vh/2 - 0.5, 11.5)
                l_end = l_start + 1.0
                ev.append((f"午餐", f"{hm(l_start)}-{hm(l_end)}", "1.0h"))
                v_end += 1.0
                lunch_done = True

            if v_end > op_e:
                v_end = op_e  # 闭园前必须离开

            ev.append((f"  游览 {s} {info['name']}", f"{hm(arr)}-{hm(v_end)}",
                        f"{vh:.1f}h(舒适) ≥ {info['min_h']:.1f}h(最小)"))

            now = v_end

        # 未吃午餐则补
        if not lunch_done:
            ev.append(("午餐", f"{hm(now)}-{hm(now+1.0)}", "1.0h"))
            now += 1.0

        # 返程
        last = st[-1]
        drv_back = D[last]['Hotel']
        ret = now + drv_back
        ev.append((f"← 返回酒店", f"{hm(now)}-{hm(ret)}", f"车程{drv_back:.1f}h"))
        now = ret

        # Day 5 特别: 退房+回家 (修复7)
        if d == 5:
            ev.append(("酒店退房", f"{hm(now)}-{hm(now+CHECK_TIME)}", "0.5h"))
            now += CHECK_TIME
            ev.append(("酒店→家（高速）", f"{hm(now)}-{hm(now+HOME_HOTEL)}", "4.0h"))
            now += HOME_HOTEL
            ev.append(("到家", hm(now), ""))
            ev.append(("晚餐", f"{hm(now)}-{hm(now+1.0)}", "1.0h（在家）"))
            now += 1.0
            ev.append(("行程结束", hm(now), ""))
        else:
            # 晚餐
            ev.append(("晚餐", f"{hm(now)}-{hm(now+1.0)}", "1.0h"))
            now += 1.0
            ev.append(("当日结束", hm(now), ""))

        tl[d] = ev
    return tl


# ====================== 主程序 ======================
if __name__ == "__main__":
    res = build_and_solve()
    if res is None:
        print("求解失败")
        exit(1)

    sel, plan = res['sel'], res['plan']
    tl = generate_timeline(plan)

    print("=" * 72)
    print("  问题二：无随机扰动下的多目标景点优选与基准行程设计")
    print("=" * 72)
    print(f"  目标函数值: {res['obj']:.2f}")
    print(f"  选中景点:   {len(sel)} 个")
    print(f"  喜好度合计: {res['like']:.1f}")
    print(f"  通勤总计:   {res['travel']:.1f}h")
    print(f"  游览总计:   {res['visit']:.1f}h")
    print()

    print("【入选景点详情】")
    for s in sorted(sel, key=lambda k: spots_info[k]['like'], reverse=True):
        inf = spots_info[s]
        print(f"  {s} {inf['name']:6s} | {inf['type']} | 喜好{inf['like']:.1f} | "
              f"游览{inf['min_h']:.1f}-{inf['comf_h']:.1f}h | 开放{inf['open_str']}")

    print()
    print("=" * 72)
    print("  五日详细基准行程时间轴")
    print("=" * 72)

    for d in range(1, 6):
        sp = plan[d]
        print(f"\n{'─'*60}")
        print(f"  第{d}天（5月{d}日）", end="")
        if d == 1:
            print(" 【抵达日：家→酒店】")
        elif d == 5:
            print(" 【返程日：退房→回家】")
        else:
            print()

        if not sp:
            print("  全天休整、自由活动")
            continue

        for evt in tl[d]:
            label, t_range, note = evt
            print(f"  {label:24s} {t_range:18s} {note}")

    # 统计
    print()
    print("=" * 72)
    print("  行程统计")
    print("=" * 72)
    print(f"  选中景点总数: {len(sel)}")
    print(f"  喜好度合计:   {res['like']:.1f}")
    print(f"  游览总时长:   {res['visit']:.1f}h（舒适）")
    print(f"  通勤总时长:   {res['travel']:.1f}h")
    print(f"  日均通勤:     {res['travel']/5:.1f}h")
    print(f"  家↔酒店:     {HOME_HOTEL*2:.1f}h（往返各1次）")

    print("\n  每日通勤分布:")
    for d in range(1, 6):
        sp = plan[d]
        if not sp:
            print(f"    第{d}天: 0.0h  ▏休整")
            continue
        t = D['Hotel'][sp[0]]
        if len(sp) == 2:
            t += D[sp[0]][sp[1]] + D['Hotel'][sp[1]]
        else:
            t += D['Hotel'][sp[0]]  # 单景点返程
        bar = '█' * int(t * 10)
        print(f"    第{d}天: {t:.1f}h  {bar}  {' → '.join(sp)}")
