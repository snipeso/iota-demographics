function [R_Squared, y_fit] = corr_poly(x, y, Degree)
arguments
    x
    y
    Degree=3
end

p = polyfit(x, y, Degree);

% Evaluate the polynomial at x
y_fit = polyval(p, x);

% Compute R²
SS_res = sum((y - y_fit).^2);
SS_tot = sum((y - mean(y)).^2);
R_Squared = 1 - SS_res / SS_tot;