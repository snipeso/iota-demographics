function remove_console_markup(File)
% Remove the command-window markup that disp() of model objects writes into a
% text/diary file (<strong>...</strong> for bold, <a href="matlab:...">...</a>
% for hyperlinks). Plain-text readers show these tags verbatim, so strip them
% in place after `diary off` to leave a clean text file.
%
% Only the specific known tags are removed -- a generic <...> strip would also
% eat substrings like "p < .001".

arguments
    File (1, :) char
end

if ~isfile(File); return; end

Raw = fileread(File);
Raw = regexprep(Raw, '</?strong>', '');     % bold markers
Raw = regexprep(Raw, '<a [^>]*>|</a>', ''); % hyperlink tags

FID = fopen(File, 'w', 'n', 'UTF-8');
if FID == -1; return; end
fprintf(FID, '%s', Raw);
fclose(FID);
end
