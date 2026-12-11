function plot_figureS11_norm_carrying_capacities_EPCregio(obj)

% Regionalized EPC (14 EF categories): five European-scale references,
% nine global references including Lund's alternative global mineral limit.
% See get_normalization_factors_EF_UE.m for the common category selection
% and the actual reference capacity and population for each category.
%
% Use : OS.plot_figureS11_norm_carrying_capacities_EPCregio()

NormFactors = get_normalization_factors_EF_UE();
PB_norway = NormFactors.PB_norway_UE;

years = [obj.State.year];
n_years = length(years);

ef_start = 24;
ef_end   = 42;
n_cats_EF = ef_end - ef_start + 1;
included = NormFactors.included_ids - ef_start + 1;

midpoint_categories = get_midpoint_categories();
cat_names_raw = {midpoint_categories(ef_start:ef_end).name};
cat_names = strrep(cat_names_raw, ' EF', '');

share = NaN(n_cats_EF, n_years);

for i = 1:n_years
    state = obj.State(i);

    for c = included
        cat_idx = ef_start + c - 1;
        [~, ~, ~, impact_fleet] = get_annual_midpoint_impacts(state, cat_idx);
        pb = PB_norway(cat_idx);
        if pb > 0
            share(c, i) = impact_fleet / pb;
        else
            share(c, i) = NaN;
        end
    end
end

fig = figure('Visible', 'off', 'Units', 'centimeters', 'Position', [0 0 40 18]);
ax = axes('Parent', fig, 'Position', [0.10 0.08 0.64 0.88]);
hold(ax, 'on');

rouge        = [0.85 0.10 0.10];
jaune        = [0.80 0.68 0.00];
bleu_fonce   = [0.08 0.20 0.55];
bleu_clair   = [0.7 0.85 1];
bleu_cyan    = [0.3 0.7  1];
vert         = [0.10 0.60 0.20];
vert_clair   = [0.50 1.00 0.00];
orange       = [0.95 0.50 0.05];
violet       = [0.55 0.10 0.75];
violet_clair = [0.70 0.50 1.00];
marron       = [0.50 0.25 0.00];
gris         = [0.50 0.50 0.50];
noir         = [0.00 0.00 0.00];

cat_colors_EF = zeros(19, 3);
cat_lines_EF  = cell(19, 1);
cat_markers_EF = cell(19, 1);

cat_colors_EF(1,:)  = bleu_clair;   cat_lines_EF{1}  = '-';  cat_markers_EF{1}  = 'none';
cat_colors_EF(2,:)  = bleu_fonce;   cat_lines_EF{2}  = '-';  cat_markers_EF{2}  = 'none';
cat_colors_EF(3,:)  = bleu_fonce;   cat_lines_EF{3}  = '--'; cat_markers_EF{3}  = 'none';
cat_colors_EF(4,:)  = bleu_fonce;   cat_lines_EF{4}  = '-';  cat_markers_EF{4}  = 'o';
cat_colors_EF(5,:)  = bleu_fonce;   cat_lines_EF{5}  = '-';  cat_markers_EF{5}  = '^';
cat_colors_EF(6,:)  = rouge;        cat_lines_EF{6}  = '-';  cat_markers_EF{6}  = 'none';
cat_colors_EF(7,:)  = violet;       cat_lines_EF{7}  = '-';  cat_markers_EF{7}  = 'none';
cat_colors_EF(8,:)  = vert;         cat_lines_EF{8}  = '-';  cat_markers_EF{8}  = 'none';
cat_colors_EF(9,:)  = vert;         cat_lines_EF{9}  = '--'; cat_markers_EF{9}  = 'none';
cat_colors_EF(10,:) = vert;         cat_lines_EF{10} = '-';  cat_markers_EF{10} = 'o';
cat_colors_EF(11,:) = jaune;        cat_lines_EF{11} = '-';  cat_markers_EF{11} = 'none';
cat_colors_EF(12,:) = jaune;        cat_lines_EF{12} = '--'; cat_markers_EF{12} = 'none';
cat_colors_EF(13,:) = marron;       cat_lines_EF{13} = '-';  cat_markers_EF{13} = 'none';
cat_colors_EF(14,:) = gris;         cat_lines_EF{14} = '-';  cat_markers_EF{14} = 'none';
cat_colors_EF(15,:) = violet_clair; cat_lines_EF{15} = '-';  cat_markers_EF{15} = 'none';
cat_colors_EF(16,:) = noir;         cat_lines_EF{16} = '-';  cat_markers_EF{16} = 'none';
cat_colors_EF(17,:) = vert_clair;   cat_lines_EF{17} = '-';  cat_markers_EF{17} = 'none';
cat_colors_EF(18,:) = orange;       cat_lines_EF{18} = '-';  cat_markers_EF{18} = 'none';
cat_colors_EF(19,:) = bleu_cyan;    cat_lines_EF{19} = '-';  cat_markers_EF{19} = 'none';

marker_step = max(1, floor(n_years / 8));

h_leg = gobjects(0,1);
leg_labels = {};
for c = included
    v = share(c, :);
    if ~all(isnan(v)) && any(v > 0)
        if strcmp(cat_markers_EF{c}, 'none')
            h = plot(ax, years, v, cat_lines_EF{c}, 'Color', cat_colors_EF(c,:), 'LineWidth', 1.8);
        else
            h = plot(ax, years, v, cat_lines_EF{c}, 'Color', cat_colors_EF(c,:), ...
                'LineWidth', 1.8, 'Marker', cat_markers_EF{c}, ...
                'MarkerFaceColor', cat_colors_EF(c,:), 'MarkerEdgeColor', cat_colors_EF(c,:), ...
                'MarkerSize', 4, 'MarkerIndices', 1:marker_step:n_years);
        end
        h_leg(end+1,1) = h;
        leg_labels{end+1} = cat_names{c};
    end
end

plot(ax, [years(1) years(end)], [1 1], '--', 'LineWidth', 3.0, 'Color', [1 0 0 0.6]);
text(ax, years(end)+0.5, 1, sprintf('Carrying capacities, EPC regionalized'), ...
    'FontSize', 10, 'Color', 'r', 'VerticalAlignment', 'middle', ...
    'HorizontalAlignment', 'left');

set(ax, 'YScale', 'log');
xlabel(ax, 'Year', 'FontSize', 10);
ylabel(ax, 'Share of Norwegian carrying capacities (EPC regionalized, log scale)', 'FontSize', 10);
grid(ax, 'on');
box(ax, 'off');
set(ax, 'FontSize', 10);

if ~isempty(h_leg)
    legend(ax, h_leg, leg_labels, 'Location', 'eastoutside', 'FontSize', 10, 'Box', 'off');
end

base_path  = fileparts(fileparts(fileparts(mfilename('fullpath'))));
output_dir = fullfile(base_path, 'Output');
if ~exist(output_dir, 'dir'), mkdir(output_dir); end
output_pdf = fullfile(output_dir, 'figureS11_norm_carrying_capacities_EPCregio.pdf');

set(fig, 'PaperUnits', 'centimeters');
set(fig, 'PaperSize', [40 18]);

drawnow;
exportgraphics(fig, output_pdf, 'ContentType', 'vector');


%% excel
base_path  = fileparts(fileparts(fileparts(mfilename('fullpath'))));
output_dir = fullfile(base_path, 'Output');

source_dir = fullfile(output_dir, 'Source_data');
if ~exist(source_dir, 'dir'), mkdir(source_dir); end
output_xlsx = fullfile(source_dir, 'figureS11_norm_carrying_capacities_EPCregio.xlsx');
if exist(output_xlsx, 'file'), delete(output_xlsx); end

header = [{'Category'}, num2cell(years)];
cat_names_EF = strrep({midpoint_categories(ef_start:ef_end).name}, ' EF', '');

% Sheet 1: only the categories included in S11 and S12.
data_out = [cat_names_EF(included)', num2cell(share(included,:))];
writecell([header; data_out], output_xlsx, 'Sheet', 'share_carrying_capacities');

% Sheet 2: actual reference values used, not the unused Sala defaults.
pb_header = {'Category', 'PB_global_or_EU', 'PB_norway_UE', 'Scale_used', ...
             'Reference_population', 'Unit'};
pb_data = cell(numel(included), 6);
for row = 1:numel(included)
    c = included(row);
    cat_idx = ef_start + c - 1;
    pb_data{row,1} = cat_names_EF{c};
    pb_data{row,2} = NormFactors.PB_reference(cat_idx);
    pb_data{row,3} = PB_norway(cat_idx);
    pb_data{row,4} = NormFactors.reference_source{cat_idx};
    pb_data{row,5} = NormFactors.reference_population(cat_idx);
    pb_data{row,6} = midpoint_categories(cat_idx).unit;
end
writecell([pb_header; pb_data], output_xlsx, 'Sheet', 'carrying_capacities_values');

fprintf('Excel saved: %s\n', output_xlsx);

fprintf('PDF saved: %s\n', output_pdf);

end