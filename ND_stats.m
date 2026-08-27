function T = ND_stats(nseeds, outdir)
% ND_STATS  Mean / min / max of FND, HND, LND for all six protocols.
%
%   FND  first node death  : round the first node dies        (stats.first_dead)
%   HND  half node death   : round the live population first   (op_per_round
%                            drops to half or fewer             <= n/2)
%   LND  last node death   : round all nodes are dead          (stats.all_dead)
%
% Each protocol is run over NSEEDS independent seeds; for every seed the three
% lifetimes are recorded, then aggregated (NaN-aware) into mean, min and max.
% A seed contributes NaN to HND or LND when that event does not occur within
% the horizon (e.g. gossip leaving isolated survivors); such NaNs are ignored
% in the aggregation.
%
%   ND_stats                 % 20 seeds, research-default network
%   ND_stats(10)             % 10 seeds
%   ND_stats(10,'results')   % also write results/nd_stats.csv
%   T = ND_stats(...);       % return a struct array of the results
%
% Run from the suite folder. Node count / horizon follow the globals
% WSN_N / WSN_RMAX (empty -> defaults n=100, rmax=2000).

    if nargin < 1 || isempty(nseeds), nseeds = 20; end
    if nargin < 2, outdir = ''; end
    seeds = 1:nseeds;

    methods = { 'LEACH',      @run_LEACH; ...
                'LEACH-RL',   @run_LEACH_RL; ...
                'PEGASIS',    @run_PEGASIS; ...
                'PEGASIS-RL', @run_PEGASIS_RL; ...
                'GOSSIP',     @run_GOSSIP; ...
                'GOSSIP-RL',  @run_GOSSIP_RL };
    M = size(methods,1);

    T = struct('name',{},'FND',{},'HND',{},'LND',{});

    for m = 1:M
        fnd = nan(1,numel(seeds));
        hnd = nan(1,numel(seeds));
        lnd = nan(1,numel(seeds));
        for s = 1:numel(seeds)
            st = methods{m,2}(seeds(s), false, 0);
            n0 = numel(st.init.X);                 % initial node count
            fnd(s) = st.first_dead;                % FND
            h = find(st.op_per_round <= n0/2, 1, 'first');   % HND
            if ~isempty(h), hnd(s) = h; end
            lnd(s) = st.all_dead;                  % LND
        end
        T(m).name = methods{m,1};
        T(m).FND  = agg(fnd);
        T(m).HND  = agg(hnd);
        T(m).LND  = agg(lnd);
    end

    print_table(T);
    if ~isempty(outdir), write_csv(T, outdir, numel(seeds)); end
end

% ----------------------------------------------------------------------
function a = agg(v)
% NaN-aware [mean min max]; returns NaNs if no finite values.
    v = v(isfinite(v));
    if isempty(v), a = [NaN NaN NaN];
    else,          a = [mean(v) min(v) max(v)]; end
end

% ----------------------------------------------------------------------
function print_table(T)
    fprintf('\n');
    fprintf('%s\n', repmat('=',1,96));
    fprintf('Node-death statistics over seeds  (mean / min / max of rounds)\n');
    fprintf('%s\n', repmat('=',1,96));
    fprintf('%-12s | %-24s | %-24s | %-24s\n', 'Protocol', ...
            '       FND', '       HND', '       LND');
    fprintf('%-12s | %8s %7s %7s | %8s %7s %7s | %8s %7s %7s\n', '', ...
            'mean','min','max','mean','min','max','mean','min','max');
    fprintf('%s\n', repmat('-',1,96));
    for m = 1:numel(T)
        fprintf('%-12s | %s | %s | %s\n', T(m).name, ...
                cell3(T(m).FND), cell3(T(m).HND), cell3(T(m).LND));
    end
    fprintf('%s\n', repmat('=',1,96));
    fprintf(['FND first node death, HND half-node death (live <= n/2), ' ...
             'LND last node death.\n'...
             '"--" = event not reached within horizon (e.g. gossip survivors).\n\n']);
end

% ----------------------------------------------------------------------
function s = cell3(a)
% format a [mean min max] triple into a fixed-width string
    s = sprintf('%8s %7s %7s', f(a(1)), f(a(2)), f(a(3)));
end
function str = f(x)
    if isnan(x), str = '--'; else, str = sprintf('%.1f', x); end
end

% ----------------------------------------------------------------------
function write_csv(T, outdir, nseed)
    if ~exist(outdir,'dir'), mkdir(outdir); end
    fn = fullfile(outdir,'nd_stats.csv');
    fid = fopen(fn,'w');
    if fid < 0, warning('cannot open %s', fn); return; end
    fprintf(fid,'Protocol,seeds,FND_mean,FND_min,FND_max,HND_mean,HND_min,HND_max,LND_mean,LND_min,LND_max\n');
    for m = 1:numel(T)
        fprintf(fid,'%s,%d,%s,%s,%s\n', T(m).name, nseed, ...
                csv3(T(m).FND), csv3(T(m).HND), csv3(T(m).LND));
    end
    fclose(fid);
    fprintf('wrote %s\n', fn);
end
function s = csv3(a)
    s = sprintf('%s,%s,%s', g(a(1)), g(a(2)), g(a(3)));
end
function str = g(x)
    if isnan(x), str = ''; else, str = sprintf('%.2f', x); end
end
