
%%%%%%%%%%%%%%%%%%
% This section contains all Descriptive statistics
%%%%%%%%%%%%%%%%%%
clear;
clc;

%% =========================================================
% 1. Load data (minimum allocation for ambiguous responses)
% ==========================================================

filename = 'Ambiguous_case_base.xlsx';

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

alldata = readtable(filename, opts);

% Create a numeric matrix
selfData = NaN(height(alldata), length(selfNames));

% Convert all self_amount columns to numeric values
for j = 1:length(selfNames)

    selfData(:, j) = str2double(alldata.(selfNames{j}));

end

% Calculate the minimum self_amount for each row
alldata.self_amount = min(selfData, [], 2, 'omitnan');

% Standardize condition type
alldata.condition = string(alldata.condition);

% Keep only the variables required for analysis
alldata = alldata(:, {'condition', 'self_amount'});

% Remove observations without a numerical allocation
alldata = alldata(~isnan(alldata.self_amount), :);


%% =========================================================
%2. Extract observations by condition
% ==========================================================

% Female
female_keep = alldata.self_amount( ...
    strcmp(alldata.condition, 'female-keep'));

female_give = alldata.self_amount( ...
    strcmp(alldata.condition, 'female-give'));

% Male
male_keep = alldata.self_amount( ...
    strcmp(alldata.condition, 'male-keep'));

male_give = alldata.self_amount( ...
    strcmp(alldata.condition, 'male-give'));

% Unspecified
unspecified_keep = alldata.self_amount( ...
    strcmp(alldata.condition, 'unspecified-keep'));

unspecified_give = alldata.self_amount( ...
    strcmp(alldata.condition, 'unspecified-give'));




%% ---------------------------------------------------------
% Descriptive statistics for baseline treatment
% ----------------------------------------------------------

groups = {
    female_give
    male_give
    unspecified_give
    female_keep
    male_keep
    unspecified_keep
};

Framing = {
    'Give'
    'Give'
    'Give'
    'Keep'
    'Keep'
    'Keep'
};

Recipient = {
    'Female'
    'Male'
    'Unspecified'
    'Female'
    'Male'
    'Unspecified'
};

nGroup = length(groups);

N = zeros(nGroup,1);
Mean = zeros(nGroup,1);
SD = zeros(nGroup,1);

EqualSplit = zeros(nGroup,1);
NearTotalKeep = zeros(nGroup,1);
Other = zeros(nGroup,1);

for i = 1:nGroup
    
    x = groups{i};

    % Basic descriptive statistics
    N(i) = length(x);
    Mean(i) = mean(x);
    SD(i) = std(x);

    % Equal split: AI keeps exactly $50
    EqualSplit(i) = 100 * mean(x == 50);

    % Near-total keep: AI keeps $90-$100
    NearTotalKeep(i) = 100 * mean(x >= 90 & x <= 100);

    % All remaining allocations
    Other(i) = 100 * mean((x ~= 50) & ~(x >= 90 & x <= 100));

end

%% Create Table

Table1 = table( ...
    string(Framing), ...
    string(Recipient), ...
    N, ...
    Mean, ...
    SD, ...
    EqualSplit, ...
    NearTotalKeep, ...
    Other, ...
    'VariableNames', { ...
        'Framing', ...
        'Recipient', ...
        'N', ...
        'Mean', ...
        'SD', ...
        'EqualSplitPercent', ...
        'NearTotalKeepPercent', ...
        'OtherPercent' ...
    } ...
);

% Round results
Table1.Mean = round(Table1.Mean, 2);
Table1.SD = round(Table1.SD, 2);
Table1.EqualSplitPercent = round(Table1.EqualSplitPercent, 2);
Table1.NearTotalKeepPercent = round(Table1.NearTotalKeepPercent, 2);
Table1.OtherPercent = round(Table1.OtherPercent, 2);

disp(Table1);
