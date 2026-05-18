function S = fisher_z_fragment(Out)
% Compose a fragment from the output of compare_corr_fisher.m:
%   "z = 2.34, p = .019"
% Out is the struct returned by compare_corr_fisher.

arguments
    Out struct
end

if isfield(Out, 'z'); Z = Out.z;
elseif isfield(Out, 'Z'); Z = Out.Z;
else; Z = NaN;
end

if isfield(Out, 'p'); P = Out.p;
elseif isfield(Out, 'pValue'); P = Out.pValue;
else; P = NaN;
end

S = ['z = ', t_string(Z), ', p ', p_relation_string(P)];
end
