%%一. 数据正向化
clear; close all;

% 1. 读取 Excel 数据矩阵 X
Y = readtable("景点矩阵_拥堵敏感度.xlsx", 'Sheet', '拥堵敏感度');
X = table2array(Y);
names = {'A1 古城老街','A2 海洋乐园','A3 滨海浴场','A4 森林公园', ...
         'A5 民俗古村','A6 山野溪谷','A7 环湖湿地','A8 亲子农庄', ...
         'A9 山地观景台','A10 文创小镇'}';
fprintf('原始矩阵 X (%d x %d):\n', size(X,1), size(X,2));
disp(X);

% 2. 对第 1~3 列正向化 (极小值 -> 极大值)
cols = 1:3;                              % 在此修改需正向化的列号
X_pos = Positivization(X, cols);         % 调用独立函数

fprintf('\n正向化后 X_pos (列 %s 已转换):\n', mat2str(cols));
disp(X_pos);
%%二. 数据标准化
X_std = standardize(X_pos, [1, 1, 1, 1]);   % 全部正向
fprintf('\n标准化后 X_std (%d x %d):\n', size(X_std,1), size(X_std,2));
disp(X_std);

%% 三. 熵权法求权重
[m, n] = size(X_std);

% 3.1 计算比重矩阵 P
P = X_std ./ sum(X_std, 1);

% 3.2 计算熵值 e_j
k = 1 / log(m);
e = zeros(1, n);
for j = 1:n
    pj = P(:, j);
    pj(pj == 0) = [];
    e(j) = -k * sum(pj .* log(pj));
end

% 3.3 计算权重 w_j
d = 1 - e;
w = d ./ sum(d);

fprintf('\n========== 熵权法权重 ==========\n');
indNames = {'游览耗时','通勤距离','拥堵敏感度','喜好度'};
for j = 1:n
    fprintf('  %s: e=%.4f  d=%.4f  w=%.4f\n', indNames{j}, e(j), d(j), w(j));
end

%% 四. TOPSIS 综合评价
% 4.1 加权标准化矩阵
W = diag(w);
V = X_std * W;

% 4.2 正理想解 A+ 和负理想解 A-
A_pos = max(V);    % 1×n
A_neg = min(V);    % 1×n

% 4.3 各对象到正负理想解的距离
D_pos = sqrt(sum((V - A_pos).^2, 2));   % m×1
D_neg = sqrt(sum((V - A_neg).^2, 2));   % m×1

% 4.4 相对贴近度 S
S = D_neg ./ (D_pos + D_neg);

% 4.5 归一化得分
S_norm = S ./ sum(S);

fprintf('\n========== TOPSIS 结果 ==========\n');
fprintf('景点         Di+       Di-       S          S_norm\n');
fprintf('----------------------------------------------------\n');
for i = 1:m
    fprintf('%-10s  %8.4f  %8.4f  %8.4f  %8.4f\n', ...
        string(names{i}), D_pos(i), D_neg(i), S(i), S_norm(i));
end

fprintf('\n排名 (按 S_norm 降序):\n');
[~, ord] = sort(S_norm, 'descend');
for k = 1:m
    fprintf('  %2d. %s: %.4f\n', k, string(names{ord(k)}), S_norm(ord(k)));
end

%% 五. 导出结果表格
outCell = cell(m+1, 7);
outCell(1,:) = {'景点', 'Di+', 'Di-', 'S', 'S_norm', '', '指标权重'};
outCell{1,7} = '';
outCell{2,7} = sprintf('游览耗时: %.4f', w(1));
outCell{3,7} = sprintf('通勤距离: %.4f', w(2));
outCell{4,7} = sprintf('拥堵敏感度: %.4f', w(3));
outCell{5,7} = sprintf('喜好度: %.4f', w(4));

for i = 1:m
    outCell{i+1,1} = names{i};
    outCell{i+1,2} = round(D_pos(i), 4);
    outCell{i+1,3} = round(D_neg(i), 4);
    outCell{i+1,4} = round(S(i), 4);
    outCell{i+1,5} = round(S_norm(i), 4);
end
writecell(outCell, 'TOPSIS_result.xlsx', 'Sheet', 'TOPSIS');
fprintf('\n结果已保存: TOPSIS_result.xlsx\n');
