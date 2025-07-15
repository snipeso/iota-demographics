function [x_fit, y_fit, best_order, best_adjR2] = best_polyfit(x, y, max_order)
arguments
    x
    y
    max_order = 4; % Default to trying degrees 1 to 4
end

best_order = 1;
best_p = [];
best_adjR2 = -Inf;


Nans = isnan(x) | isnan(y);

x(Nans) = [];
y(Nans) = [];
   n = length(x);

for order = 1:max_order
    p = polyfit(x, y, order);
    y_fit = polyval(p, x);

    % Calculate R²
    SS_res = sum((y - y_fit).^2);
    SS_tot = sum((y - mean(y)).^2);
    R2 = 1 - SS_res / SS_tot;

    % if R2 > best_R2
    %     best_R2 = R2;
    %     best_order = order;
    %     best_p = p;
    % end

     adjR2 = 1 - ((1 - R2) * (n - 1) / (n - order - 1));

        if adjR2 > best_adjR2
            best_adjR2 = adjR2;
            best_order = order;
            best_p = p;
        end
end

% Evaluate best fit on x
y_fit = polyval(best_p, x);

% Sort x and y for plotting
[x_fit, sort_idx] = sort(x);
y_fit = y_fit(sort_idx);
end
