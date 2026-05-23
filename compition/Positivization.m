function X_pos = Positivization(X, cols)
%   极小值指标正向
%
%   输入:
%     X    - 原始数据矩阵 (m × n), m个评价对象, n个指标
%     cols - 需正向化的列索引向量 (1 × k)
%
%   输出:
%     X_pos - 正向化后的矩阵 (m × n)
%
%   转换公式: x' = max(x) - x

X_pos = X;

for j = cols(:)'
    xj = X(:, j);
    X_pos(:, j) = max(xj) - xj;
end
end
