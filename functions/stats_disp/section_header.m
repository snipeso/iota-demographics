function section_header(Title)
% Print a visually distinct section header to the command window. Used by
% stats blocks in figure scripts to delimit one section's results from
% the next.

Bar = repmat('=', 1, 72);
fprintf('\n%s\n  %s\n%s\n', Bar, Title, Bar);
end
