%% 问题一：景点特征分析与组合优先级研究
clear; close all;

% ============================================================
% 1. 原始数据
% ============================================================
names = {'A1 古城老街','A2 海洋乐园','A3 滨海浴场','A4 森林公园', ...
         'A5 民俗古村','A6 山野溪谷','A7 环湖湿地','A8 亲子农庄', ...
         'A9 山地观景台','A10 文创小镇'}';

types = {'人文古迹','主题游乐','休闲度假','自然山林', ...
         '人文乡村','自然徒步','生态休闲','亲子休闲', ...
         '自然观景','人文休闲'}';

open_time = {'8:00-17:30','9:00-18:00','全天','8:00-17:00', ...
             '8:00-17:30','8:00-17:00','全天','9:00-18:00', ...
             '8:00-17:30','9:00-20:00'}';

t_min = [2.0, 3.0, 1.0, 3.5, 2.0, 3.0, 1.5, 2.0, 1.5, 2.0]';
t_comf = [3.5, 5.0, 3.0, 4.5, 3.0, 4.0, 2.5, 3.0, 2.5, 3.0]';
pref = [8.6, 9.2, 7.5, 8.0, 7.2, 7.8, 6.8, 8.3, 7.0, 7.6]';

% 车程矩阵 (11x11: 酒店 + 10景点)
D_full = [0.0 0.5 0.8 0.3 1.5 0.6 1.2 0.4 0.7 1.0 0.5;
          0.5 0.0 0.4 0.6 1.2 0.3 1.0 0.5 0.3 0.8 0.2;
          0.8 0.4 0.0 0.5 1.0 0.6 0.9 0.7 0.2 0.6 0.3;
          0.3 0.6 0.5 0.0 1.3 0.8 1.4 0.2 0.6 1.1 0.5;
          1.5 1.2 1.0 1.3 0.0 1.0 0.4 1.4 0.9 0.3 1.1;
          0.6 0.3 0.6 0.8 1.0 0.0 0.8 0.7 0.5 0.7 0.4;
          1.2 1.0 0.9 1.4 0.4 0.8 0.0 1.3 0.8 0.5 0.9;
          0.4 0.5 0.7 0.2 1.4 0.7 1.3 0.0 0.6 1.0 0.4;
          0.7 0.3 0.2 0.6 0.9 0.5 0.8 0.6 0.0 0.5 0.3;
          1.0 0.8 0.6 1.1 0.3 0.7 0.5 1.0 0.5 0.0 0.7;
          0.5 0.2 0.3 0.5 1.1 0.4 0.9 0.4 0.3 0.7 0.0];

% 提取景点间车程矩阵 (10x10)
D = D_full(2:end, 2:end);
D = (D + D') / 2;

% 每个景点的平均通勤距离 (到其他9个景点)
avg_dist = sum(D, 2) / (size(D,2) - 1);

% 到酒店的距离
dist_hotel = D_full(1, 2:end)';

n = 10;

fprintf('========== 问题一：景点特征分析与组合优先级研究 ==========\n\n');

% ============================================================
% 2. 类型归类分析
% ============================================================
fprintf('=== 一、景点类型归类 ===\n');
type_list = unique(types);
fprintf('共%d种景点类型:\n', length(type_list));
for t = 1:length(type_list)
    idx = strcmp(types, type_list{t});
    fprintf('  [%s]: ', type_list{t});
    fprintf('%s  ', names{idx});
    fprintf('\n');
end

% 类型大类归并
categories = cell(n, 1);
for i = 1:n
    t = types{i};
    if contains(t, '人文')
        categories{i} = '人文类';
    elseif contains(t, '自然')
        categories{i} = '自然类';
    elseif contains(t, '休闲')
        categories{i} = '休闲类';
    elseif contains(t, '主题')
        categories{i} = '主题类';
    elseif contains(t, '亲子')
        categories{i} = '亲子类';
    else
        categories{i} = '其他';
    end
end
fprintf('\n大类归并 (5类):\n');
cat_list = unique(categories);
for c = 1:length(cat_list)
    idx = strcmp(categories, cat_list{c});
    fprintf('  %s: ', cat_list{c});
    fprintf('%s  ', names{idx});
    fprintf('\n');
end

% ============================================================
% 3. 多维特征分析 (四维度汇总)
% ============================================================
fprintf('\n=== 二、四维特征数据汇总 ===\n');
fprintf('景点           类型       游览耗时 通勤距离 拥堵敏感度 喜好度\n');
fprintf('-------------------------------------------------------------\n');

% 拥堵敏感度 (用 comfort time)
X_cs = [t_comf, avg_dist];
X_cs_std = standardize(X_cs, [1, 1]);
CS = 0.5 * X_cs_std(:, 1) + 0.5 * X_cs_std(:, 2);

% 四维特征矩阵
features = [t_comf, avg_dist, CS, pref];

for i = 1:n
    fprintf('%-12s %-6s %8.1f %8.2f %10.4f %8.1f\n', ...
        names{i}, types{i}, t_comf(i), avg_dist(i), CS(i), pref(i));
end

% 描述统计
fprintf('\n--- 描述统计 ---\n');
feat_names = {'舒适游览时长(h)','平均通勤距离(h)','拥堵敏感度','喜好度'};
for j = 1:4
    fprintf('  %s: min=%.2f  max=%.2f  mean=%.2f  std=%.2f\n', ...
        feat_names{j}, min(features(:,j)), max(features(:,j)), ...
        mean(features(:,j)), std(features(:,j)));
end

% ============================================================
% 4. 可联动景点组合 (基于车程矩阵)
% ============================================================
fprintf('\n=== 三、可联动景点组合 (车程 <= 0.3h) ===\n');
threshold = 0.3;
[irow, icol] = find(triu(D, 1) & D <= threshold);
pairs = [irow, icol];
pair_dist = zeros(size(pairs,1), 1);
for k = 1:size(pairs,1)
    pair_dist(k) = D(pairs(k,1), pairs(k,2));
end
[~, ord] = sort(pair_dist);
for k = 1:length(ord)
    idx = ord(k);
    fprintf('  %s <-> %s : %.1f h\n', ...
        names{pairs(idx,1)}, names{pairs(idx,2)}, pair_dist(idx));
end

% MST 主干连接
G = graph(D, 'upper');
T = minspantree(G);
fprintf('\n--- MST 主干联动网络 (总车程=%.1fh) ---\n', sum(T.Edges.Weight));
for k = 1:size(T.Edges,1)
    e = T.Edges.EndNodes(k,:);
    fprintf('  %s -- %s : %.1f h\n', names{e(1)}, names{e(2)}, T.Edges.Weight(k));
end

% ============================================================
% 5. 四维优先级筛选 (TOPSIS-熵权)
% ============================================================
fprintf('\n=== 四、四维优先级筛选 (TOPSIS-熵权法) ===\n');

% 指标方向: 游览耗时(正-越大越耗时)、通勤距离(正)、拥堵敏感度(正)、喜好度(正-越大越好)
% 但优先级高低需考虑: 低游览耗时+低通勤+低拥堵+高喜好 = 高优先级
% 对前三列正向化 (转极小→极大)
X_raw = features;
X_pos = X_raw;
for j = 1:3
    X_pos(:, j) = max(X_raw(:, j)) - X_raw(:, j);
end
% 喜好度已是正向 (越大越好)

% 标准化
X_std = standardize(X_pos, [1, 1, 1, 1]);

% 熵权法
[m, n_feat] = size(X_std);
P = X_std ./ sum(X_std, 1);
k = 1 / log(m);
e = zeros(1, n_feat);
for j = 1:n_feat
    pj = P(:, j);
    pj(pj == 0) = [];
    e(j) = -k * sum(pj .* log(pj));
end
d_val = 1 - e;
w = d_val ./ sum(d_val);

fprintf('指标权重 (熵权法):\n');
for j = 1:n_feat
    fprintf('  %s: e=%.4f  w=%.4f\n', feat_names{j}, e(j), w(j));
end

% TOPSIS
W = diag(w);
V = X_std * W;
A_pos = max(V);
A_neg = min(V);
D_pos = sqrt(sum((V - A_pos).^2, 2));
D_neg = sqrt(sum((V - A_neg).^2, 2));
S = D_neg ./ (D_pos + D_neg);
S_norm = S ./ sum(S);

% 综合排名
fprintf('\n--- 综合优先级排名 ---\n');
fprintf('排名 景点           D+       D-       S        S_norm   优先级\n');
fprintf('------------------------------------------------------------\n');
[~, ord] = sort(S_norm, 'descend');
priority = cell(n, 1);
for k = 1:n
    idx = ord(k);
    if k <= 3
        priority{idx} = '高';
    elseif k <= 7
        priority{idx} = '中';
    else
        priority{idx} = '低';
    end
    fprintf('%2d   %-12s %8.4f %8.4f %8.4f %8.4f  %s\n', ...
        k, names{idx}, D_pos(idx), D_neg(idx), S(idx), S_norm(idx), priority{idx});
end

% ============================================================
% 6. 汇总输出表格
% ============================================================
fprintf('\n========== 汇总：景点优先级备选池 ==========\n');
fprintf('景点           类型       舒适游览 通勤距离 拥堵敏感度 喜好度 优先级 可联动景点\n');
fprintf('----------------------------------------------------------------------------\n');
for i = 1:n
    % 找该景点的最近联动景点 (车程最小)
    d_row = D(i, :);
    d_row(i) = inf;
    [min_d, nearest] = min(d_row);
    fprintf('%-12s %-8s %7.1f %8.2f %10.4f %7.1f  %-4s   %s(%.1fh)\n', ...
        names{i}, types{i}, t_comf(i), avg_dist(i), CS(i), pref(i), ...
        priority{i}, names{nearest}, min_d);
end

% ============================================================
% 7. 保存结果
% ============================================================
out = cell(n+1, 10);
out(1,:) = {'景点','类型','大类','舒适游览(h)','通勤距离(h)','拥堵敏感度','喜好度','S_norm','优先级','最近联动景点'};
for i = 1:n
    d_row = D(i, :); d_row(i) = inf;
    [~, nearest] = min(d_row);
    out{i+1,1} = names{i};
    out{i+1,2} = types{i};
    out{i+1,3} = categories{i};
    out{i+1,4} = t_comf(i);
    out{i+1,5} = round(avg_dist(i), 2);
    out{i+1,6} = round(CS(i), 4);
    out{i+1,7} = pref(i);
    out{i+1,8} = round(S_norm(i), 4);
    out{i+1,9} = priority{i};
    out{i+1,10} = sprintf('%s(%.1fh)', names{nearest}, min(D(i, setdiff(1:n,i))));
end
writecell(out, 'problem1_result.xlsx', 'Sheet', '问题一结果');
fprintf('\n结果已保存: problem1_result.xlsx\n');
