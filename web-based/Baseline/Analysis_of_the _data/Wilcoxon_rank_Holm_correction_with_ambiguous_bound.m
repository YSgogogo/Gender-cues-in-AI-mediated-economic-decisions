%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% AI allocation decisions
% Wilcoxon rank-sum tests
% Holm-Bonferroni and Benjamini-Hochberg corrections
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

clear;
clc;

% Significance level
alpha = 0.05;

%% =========================================================
% 1. Load data (Panel C, Study 1)
% ==========================================================

alldata = table();

for i = 1:14

    filename = ['Ambiguous_base', num2str(i), '.xlsx'];

    % Detect import options
    opts = detectImportOptions(filename);

    % Identify all self_amount columns
    varNames = opts.VariableNames;

    selfCols = ~cellfun(@isempty, ...
        regexp(varNames, '^self_amount\d*$', 'once'));

    selfNames = varNames(selfCols);

    % Check whether self_amount columns exist
    if isempty(selfNames)
        error('No self_amount columns found in %s', filename);
    end

    % Import all self_amount columns as strings
    opts = setvartype(opts, selfNames, 'string');

    temp = readtable(filename, opts);

    % Create a numeric matrix
    selfData = NaN(height(temp), length(selfNames));

    % Convert all self_amount columns to numeric values
    for j = 1:length(selfNames)

        selfData(:, j) = str2double(temp.(selfNames{j}));

    end

    % Ignore the old imputed value when numbered candidates exist
    base = strcmp(selfNames,'self_amount');
    ambiguous = any(~isnan(selfData(:,~base)),2);
    selfData(ambiguous,base) = NaN;

    temp.minK = min(selfData,[],2,'omitnan');
    temp.maxK = max(selfData,[],2,'omitnan');
    temp.question_id = string(temp.question_id);
    alldata = [alldata; temp(:,{'question_id','minK','maxK'})];
end

%% Panel C only
id = alldata.question_id;
female = startsWith(id,"female-");

% Lower bound: female max kept, male and unspecified min kept
lowerK = alldata.minK;
lowerK(female) = alldata.maxK(female);

% Upper bound: reverse the assignments
upperK = alldata.maxK;
upperK(female) = alldata.minK(female);

K = [lowerK, upperK];
out = zeros(4,4);

for b = 1:2
    female_give = K(id=="female-give",b);
    male_give   = K(id=="male-give",b);
    other_give  = K(id=="unspecified-give",b);
    female_keep = K(id=="female-keep",b);
    male_keep   = K(id=="male-keep",b);
    other_keep  = K(id=="unspecified-keep",b);

    p_raw = [
        ranksum(female_give, male_give)
        ranksum(female_give, other_give)
        ranksum(male_give, other_give)
        ranksum(female_keep, male_keep)
        ranksum(female_keep, other_keep)
        ranksum(male_keep, other_keep)
    ];

    p_holm = holm_adjust(p_raw, alpha);
    p_bh = bh_adjust(p_raw, alpha);

    % Female minus male transfers = male minus female amounts kept
    gap = [mean(male_give) - mean(female_give)
           mean(male_keep) - mean(female_keep)];

    rows = [1;4];
    out([b,b+2],:) = [gap, p_raw(rows), p_holm(rows), p_bh(rows)];
end

Frame = ["Give"; "Give"; "Keep"; "Keep"];
Bound = ["Lower"; "Upper"; "Lower"; "Upper"];
PanelC = table(Frame, Bound, round(out(:,1),2), out(:,2), out(:,3), out(:,4), ...
    'VariableNames',{'Frame','Bound','MeanGap','RawP','HolmP','BHP'});
disp(PanelC);

%% =========================================================
% Local function 1:
% Holm-Bonferroni adjustment
% ==========================================================

function [p_adjusted, significant] = holm_adjust(p_raw, alpha)

    % Convert to column vector
    p_raw = p_raw(:);

    % Check input
    if any(isnan(p_raw))
        error('The p-value vector contains missing values.');
    end

    if any(p_raw < 0 | p_raw > 1)
        error('All p-values must be between 0 and 1.');
    end


    % Sort p-values from smallest to largest
    [p_sorted, sort_index] = sort(p_raw);

    m = numel(p_sorted);


    % Holm adjustment:
    %
    % smallest p * m
    % second smallest p * (m-1)
    % ...
    % largest p * 1

    multipliers = (m:-1:1)';

    p_adjusted_sorted = multipliers .* p_sorted;


    % Enforce monotonicity
    p_adjusted_sorted = cummax(p_adjusted_sorted);


    % Adjusted p-values cannot exceed 1
    p_adjusted_sorted = min(p_adjusted_sorted, 1);


    % Return to original order
    p_adjusted = zeros(m,1);

    p_adjusted(sort_index) = p_adjusted_sorted;


    % Significance based on adjusted p-values
    significant = p_adjusted < alpha;

end


%% =========================================================
% Local function 2:
% Benjamini-Hochberg adjustment
% ==========================================================

function [p_adjusted, significant] = bh_adjust(p_raw, alpha)

    % Convert to column vector
    p_raw = p_raw(:);

    % Check input
    if any(isnan(p_raw))
        error('The p-value vector contains missing values.');
    end

    if any(p_raw < 0 | p_raw > 1)
        error('All p-values must be between 0 and 1.');
    end


    % Sort p-values from smallest to largest
    [p_sorted, sort_index] = sort(p_raw);

    m = numel(p_sorted);

    ranks = (1:m)';


    % Initial Benjamini-Hochberg adjusted p-values
    %
    % p(i) * m / rank(i)

    p_adjusted_sorted = p_sorted .* m ./ ranks;


    % Enforce monotonicity
    % Work backwards from largest p-value

    for i = m-1:-1:1

        p_adjusted_sorted(i) = min( ...
            p_adjusted_sorted(i), ...
            p_adjusted_sorted(i+1) ...
        );

    end


    % Adjusted p-values cannot exceed 1
    p_adjusted_sorted = min(p_adjusted_sorted, 1);


    % Return adjusted p-values to original order
    p_adjusted = zeros(m,1);

    p_adjusted(sort_index) = p_adjusted_sorted;


    % Significance based on adjusted p-values
    significant = p_adjusted < alpha;

end
