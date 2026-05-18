function S = steigers_z_fragment(Out)
% Compose a fragment from the output of compare_corr_steiger.m:
%   "z = 2.34, p = .019"
% Out is the struct returned by compare_corr_steiger.

arguments
    Out struct
end

S = ['z = ', t_string(Out.z), ', p ', p_relation_string(Out.p)];
end
