%% 拥堵敏感度计算
% 公式: 拥堵敏感度 = 0.5 * Z_游览耗时 + 0.5 * Z_通勤距离
% 调用独立标准化函数 standardize.m
clear; close all;

% ============================================================
% 1. 读取 Excel 数据
% ============================================================
srcFile = 'c:\Users\oobe\Documents\景点矩阵.xlsx';
raw = readcell(srcFile, 'Sheet', 'Sheet1');

% 提取表头与数据
headers = raw(1, :);
names   = raw(2:end, 1);                     % 景点名 (10×1)
X0      = cell2mat(raw(2:end, 2:end));       % 数值矩阵 (10×4)

% 列索引: 1=游览耗时, 2=通勤距离, 3=拥堵敏感度(空), 4=喜好度
time_col = 1;
dist_col = 2;
like_col = 4;

time_raw = X0(:, time_col);   % 游览耗时
dist_raw = X0(:, dist_col);   % 通勤距离
like     = X0(:, like_col);   % 喜好度

fprintf('========== 拥堵敏感度计算 ==========\n\n');

% ============================================================
% 2. 标准化 (两个指标均为正向: 值越大越拥堵敏感)
% ============================================================
dir = [1, 1];  % 均为正向
X_input = [time_raw, dist_raw];
X_std = standardize(X_input, dir);

Z_time = X_std(:, 1);  % 标准化游览耗时
Z_dist = X_std(:, 2);  % 标准化通勤距离

% ============================================================
% 3. 计算拥堵敏感度
% ============================================================
CS = 0.5 * Z_time + 0.5 * Z_dist;

% ============================================================
% 4. 输出结果
% ============================================================
fprintf('景点    游览耗时  标准化   通勤距离  标准化   拥堵敏感度\n');
fprintf('--------------------------------------------------------\n');
for i = 1:length(names)
    fprintf('%-6s  %6.2f   %6.4f   %6.2f   %6.4f   %10.4f\n', ...
        string(names{i}), time_raw(i), Z_time(i), dist_raw(i), Z_dist(i), CS(i));
end

% 排名
fprintf('\n=== 拥堵敏感度排名 (高→低) ===\n');
[~, ord] = sort(CS, 'descend');
for k = 1:length(ord)
    fprintf('  %2d. %s: %.4f\n', k, string(names{ord(k)}), CS(ord(k)));
end

% ============================================================
% 5. 写入 Excel (保留原有列, 仅填入拥堵敏感度并附加标准化详情)
% ============================================================
outFile = '景点矩阵_拥堵敏感度.xlsx';

% 构造输出表
outData = cell(length(names) + 1, 7);
outData(1, :) = {'景点', '游览耗时', '通勤距离', '拥堵敏感度', '喜好度', 'Z_游览耗时', 'Z_通勤距离'};
for i = 1:length(names)
    outData{i+1, 1} = names{i};
    outData{i+1, 2} = time_raw(i);
    outData{i+1, 3} = dist_raw(i);
    outData{i+1, 4} = round(CS(i), 4);
    outData{i+1, 5} = like(i);
    outData{i+1, 6} = round(Z_time(i), 4);
    outData{i+1, 7} = round(Z_dist(i), 4);
end

writecell(outData, outFile, 'Sheet', '拥堵敏感度');
fprintf('\n结果已保存至: %s\n', outFile);
