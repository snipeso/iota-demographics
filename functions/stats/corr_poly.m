function [R_Squared, x_fit, y_fit] = corr_poly(x, y, Degree)
arguments
    x
    y
    Degree=3
end

Nans = isnan(x) | isnan(y);

x(Nans) = [];
y(Nans) = [];

p = polyfit(x, y, Degree);

% Evaluate the polynomial at x
y_fit = polyval(p, x);

% Compute R²
SS_res = sum((y - y_fit).^2);
SS_tot = sum((y - mean(y)).^2);
R_Squared = 1 - SS_res / SS_tot;

% sort
[x_fit, sort_idx] = sort(x);
y_fit = y_fit(sort_idx);