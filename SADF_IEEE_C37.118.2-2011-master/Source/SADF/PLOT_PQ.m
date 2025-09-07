% Read the data from the CSV file
data = readtable('predicted_PQ_forecast.csv');

% Extract the timestamp and the specific columns
time = data.Timestamp;
p_values = data.Total_P;
q_values = data.Total_Q;

% Create a new figure
figure;

% Plot Total_P against time
plot(time, p_values, 'b-', 'LineWidth', 1.5); % Blue line for P

% Hold the current plot to add the second line
hold on;

% Plot Total_Q against time
plot(time, q_values, 'r-', 'LineWidth', 1.5); % Red line for Q

% Release the hold
hold off;

% Add title, labels, and a legend
title('Total P and Total Q against Time');
xlabel('Timestamp');
ylabel('Value');
legend('Total P', 'Total Q');

% Improve readability of x-axis labels
xtickangle(45);

% Add grid for better readability
grid on;