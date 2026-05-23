%% 车程矩阵 → 直观路线图
% 基于第四页"两两点位基准车程矩阵"可视化
% 国赛 C 题 — "五一"五日自驾景点优选与行程规划
clear; close all;

% ============================================================
% 1. 输入车程矩阵 (单位: 小时)
% 第1行/列为出发地(起点), 第2~11行/列为景点 A1~A10
% 数据来源: 第四页表(3)
% ============================================================
D = [
    0.0  0.5  0.8  0.3  1.5  0.6  1.2  0.4  0.7  1.0  0.5;
    0.5  0.0  0.4  0.6  1.2  0.3  1.0  0.5  0.3  0.8  0.2;
    0.8  0.4  0.0  0.5  1.0  0.6  0.9  0.7  0.2  0.6  0.3;
    0.3  0.6  0.5  0.0  1.3  0.8  1.4  0.2  0.6  1.1  0.5;
    1.5  1.2  1.0  1.3  0.0  1.0  0.4  1.4  0.9  0.3  1.1;
    0.6  0.3  0.6  0.8  1.0  0.0  0.8  0.7  0.5  0.7  0.4;
    1.2  1.0  0.9  1.4  0.4  0.8  0.0  1.3  0.8  0.5  0.9;
    0.4  0.5  0.7  0.2  1.4  0.7  1.3  0.0  0.6  1.0  0.4;
    0.7  0.3  0.2  0.6  0.9  0.5  0.8  0.6  0.0  0.5  0.3;
    1.0  0.8  0.6  1.1  0.3  0.7  0.5  1.0  0.5  0.0  0.7;
    0.5  0.2  0.3  0.5  1.1  0.4  0.9  0.4  0.3  0.7  0.0;
];
D = (D + D') / 2;  % 对称化

% 节点标签
nodeNames = {'起点', 'A1', 'A2', 'A3', 'A4', 'A5', 'A6', 'A7', 'A8', 'A9', 'A10'};
n = length(nodeNames);

% ============================================================
% 2. 经典多维尺度分析 — 手动实现 (无需额外工具箱)
% ============================================================
D2 = D .^ 2;
J = eye(n) - ones(n) / n;
B = -0.5 * J * D2 * J;
[V, L] = eig(B);
[evals, idx] = sort(diag(L), 'descend');
evecs = V(:, idx);
coords = evecs(:, 1:2) * sqrt(diag(evals(1:2)));

% 应力值
d_ij = zeros(n);
for i = 1:n
    for j = 1:n
        d_ij(i,j) = norm(coords(i,:) - coords(j,:));
    end
end
stress = sqrt(sum((D - d_ij).^2, 'all') / sum(D.^2, 'all'));
fprintf('MDS stress: %.4f\n', stress);

% ============================================================
% 3. 构建全连接图, 提取最小生成树 (MST)
% ============================================================
[irow, icol] = find(triu(D, 1));
edgeWeights = D(sub2ind(size(D), irow, icol));
G_full = graph(irow, icol, edgeWeights, n);
T = minspantree(G_full);

fprintf('MST 边数: %d (总边数: %d)\n', numedges(T), numedges(G_full));

% ============================================================
% 4. 绘制 — 两张图合并输出
% ============================================================
figure('Position', [50, 80, 1700, 720], 'Color', 'w');

% ---------- 左: MST 路线图 ----------
subplot(1, 2, 1);

% 节点颜色: 起点红色, 景点按距起点车程着色
nodeColor = zeros(n, 3);
nodeColor(1, :) = [0.9, 0.2, 0.2];  % 起点红色

distFromStart = D(1, 2:end);
dMin = min(distFromStart); dMax = max(distFromStart);
for i = 2:n
    t = (distFromStart(i-1) - dMin) / (dMax - dMin + 1e-9);
    nodeColor(i, :) = [0.2, 0.5, 0.8] * (1 - t) + [0.2, 0.7, 0.3] * t;
end

h = plot(T, 'XData', coords(:,1), 'YData', coords(:,2), ...
    'NodeLabel', nodeNames, ...
    'NodeColor', nodeColor, ...
    'MarkerSize', 14, ...
    'NodeFontSize', 10, ...
    'NodeFontWeight', 'bold', ...
    'LineWidth', 2.5, ...
    'EdgeColor', [0.3, 0.3, 0.3], ...
    'EdgeAlpha', 0.85);

% 边标签
mstEdges = T.Edges.EndNodes;
mstWeights = T.Edges.Weight;
labeledge(h, mstEdges(:,1), mstEdges(:,2), compose('%.1f', mstWeights));
h.EdgeLabelColor = [0.7, 0.1, 0.1];
h.EdgeFontSize = 9;
h.EdgeFontWeight = 'bold';

title({'景点点位路线网络图 — 最小生成树 (MST)'; ...
       ['MDS stress = ', num2str(stress, '%.4f'), ...
        '    |    总车程 = ', num2str(sum(mstWeights), '%.1f'), ' h']}, ...
    'FontSize', 13, 'FontWeight', 'bold');
axis equal; grid on; box on;

% 图例说明
hold on;
h0 = plot(NaN, NaN, 'ro', 'MarkerSize', 10, 'MarkerFaceColor', [0.9, 0.2, 0.2]);
h1 = plot(NaN, NaN, 'o', 'Color', [0.2, 0.5, 0.8], 'MarkerSize', 10, 'MarkerFaceColor', [0.2, 0.5, 0.8]);
h2 = plot(NaN, NaN, 'o', 'Color', [0.2, 0.7, 0.3], 'MarkerSize', 10, 'MarkerFaceColor', [0.2, 0.7, 0.3]);
legend([h0, h1, h2], {'出发地(起点)', '近距景点', '远距景点'}, ...
    'Location', 'best', 'FontSize', 9);
hold off;

% ---------- 右: 热力图 ----------
subplot(1, 2, 2);
imagesc(D);
colormap(gca, flipud(hot));
c = colorbar;
c.Label.String = '车程 (h)';
c.Label.FontSize = 11;

% 标注数值 (上三角)
for i = 1:n
    for j = 1:n
        if i == j
            text(j, i, '·', 'HorizontalAlignment', 'center', ...
                'FontSize', 14, 'Color', [0.5, 0.5, 0.5], 'FontWeight', 'bold');
        else
            % 根据数值深浅选择文字颜色
            if D(i,j) > 0.9
                txtColor = 'w';
            else
                txtColor = 'k';
            end
            text(j, i, sprintf('%.1f', D(i,j)), 'HorizontalAlignment', 'center', ...
                'FontSize', 8, 'Color', txtColor);
        end
    end
end

set(gca, 'XTick', 1:n, 'XTickLabel', nodeNames, 'YTick', 1:n, 'YTickLabel', nodeNames, ...
    'FontSize', 9, 'XAxisLocation', 'top');
title('两两点位基准车程矩阵 (h)', 'FontSize', 13, 'FontWeight', 'bold');
axis equal tight;

% ============================================================
% 5. 文字统计
% ============================================================
fprintf('\n=== 车程统计 ===\n');
fprintf('范围: %.1f ~ %.1f h,  均值: %.2f h\n', min(D(D>0)), max(D(D>0)), mean(D(D>0)));

fprintf('\n=== 离起点最近景点 ===\n');
[dsort, order] = sort(D(1, 2:end));
for k = 1:min(5, length(order))
    fprintf('  A%d: %.1f h\n', order(k), dsort(k));
end

fprintf('\n=== MST 关键连接 (边) ===\n');
mstTbl = T.Edges;
mstTbl = sortrows(mstTbl, 'Weight');
for k = 1:size(mstTbl, 1)
    e = mstTbl.EndNodes(k, :);
    fprintf('  %s — %s : %.1f h\n', nodeNames{e(1)}, nodeNames{e(2)}, mstTbl.Weight(k));
end

% ============================================================
% 6. 保存
% ============================================================
saveas(gcf, 'route_map.png');
fprintf('\n图片已保存: route_map.png\n');
