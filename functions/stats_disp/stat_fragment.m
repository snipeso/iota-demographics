function S = stat_fragment(Stats, opts)
% Compose a statistics fragment straight from a stats struct, labelling the
% test statistic with a unique id so the test can be inferred from the text.
%
% The test is read from Stats.StatID (set by the statistic function itself,
% e.g. paired_ttest / unpaired_ttest / compare_corr_steiger). Each id prints
% a fixed set of information:
%
%   t_paired   : "t_paired = 3.21, p < .001, d = .42, Np = 312"
%   t_unpaired : "t_unpaired = 2.10, p = .037, d = .31"   (group Ns reported
%                alongside the per-group descriptives by the caller)
%   z_steiger  : "z_steiger = 2.34, p = .019"
%   z_fisher   : "z_fisher = 1.98, p = .048"
%   z_perm     : "z_perm = 3.45, p < .001"   (permutation z, empirical p)
%
% N is shown inside the fragment only when it is a single pooled value (the
% paired case); unpaired tests carry a per-group [n1; n2] and report those
% next to the group means instead.
%
% Name-value options:
%   NLabel : printed count unit: 'Np' (default), 'Nr', or an explicit unit.
%            Use '' to omit N (for example when reporting df instead).
%   StatLabel : optional display label, e.g. 't'; defaults to Stats.StatID.
%   p  : override the displayed p-value (e.g. an FDR-corrected p that differs
%        from the raw Stats.p).
%   df : append "df = X". Only pass this when df departs from the sample size
%        (e.g. a Welch-corrected unpaired test); otherwise N is sufficient.
%
% Correlations are not handled here: they print a plain "r = ..." via
% corr_fragment. If a second kind of correlation is ever added, give it a
% distinct id there (e.g. r_spearman) -- see corr_fragment.m.

arguments
    Stats struct
    opts.p = []
    opts.df = []
    opts.NLabel (1,:) char = 'Np'
    opts.StatLabel (1,:) char = ''
end

if ~isfield(Stats, 'StatID')
    error('stat_fragment:missingStatID', ...
        'Stats struct has no StatID field; set it in the statistic function.')
end

p = Stats.p;
if ~isempty(opts.p); p = opts.p; end
StatLabel = Stats.StatID;
if ~isempty(opts.StatLabel); StatLabel = opts.StatLabel; end

switch Stats.StatID
    case {'t_paired', 't_unpaired'}
        Parts = {[StatLabel, ' = ', num_string(Stats.t)], ['p ', p_relation_string(p)]};
        if isfield(Stats, 'd') && isfinite(Stats.d)
            Parts{end+1} = ['d = ', d_string(Stats.d)];
        end
        if ~isempty(opts.NLabel) && isfield(Stats, 'N') && isscalar(Stats.N) && isfinite(Stats.N)
            Parts{end+1} = [opts.NLabel, ' = ', n_string(Stats.N)];
        end
        if ~isempty(opts.df) && isfinite(opts.df)
            Parts{end+1} = ['df = ', n_string(opts.df)];
        end

    case {'z_steiger', 'z_fisher', 'z_perm'}
        Parts = {[StatLabel, ' = ', num_string(Stats.z)], ['p ', p_relation_string(p)]};

    otherwise
        error('stat_fragment:unknownStatID', ...
            'Unrecognised StatID "%s".', Stats.StatID)
end

S = strjoin(Parts, ', ');
end
