function r = pearsonR(x, y)
%PEARSONR  Pearson correlation of two vectors (no Statistics Toolbox needed).
    c = corrcoef(double(x(:)), double(y(:)));
    r = c(1,2);
end
