package AppPackage;

import java.sql.*;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Scanner;

import static AppPackage.AppUtils.*;

public class App {
    private static final String DB_HOST = System.getenv("DB_HOST");
    private static final String DB_PORT = System.getenv("DB_PORT");
    private static final String DB_NAME = System.getenv("DB_NAME");
    private static final String DB_USER = System.getenv("DB_USER");
    private static final String DB_PASSWORD = System.getenv("DB_PASSWORD");
    private static final String DB_URL = String.format(
            "jdbc:mysql://%s:%s/%s", DB_HOST, DB_PORT, DB_NAME);

    private static final List<String> ALLOWED_TABLES = Arrays.asList(
            "User", "ElectricityUsage", "Transportation", "WaterUsage",
            "WasteGeneration", "Achievement", "UserAchievement"
    );

    public static void main(String[] args) throws SQLException {
        displayWelcome();
        handleMenuChoice();
    }

    public static void displayWelcome() {
        System.out.println("""
                                
                                
                 Welcome to the Sustainability Tracker Management System.
                 Your actions will directly interact with the database.
                                
                """);
    }

    public static void handleMenuChoice() throws SQLException {
        Connection connection = null;
        Scanner scanner = new Scanner(System.in);

        try {
            if (DB_HOST == null || DB_PORT == null || DB_NAME == null ||
                    DB_USER == null || DB_PASSWORD == null) {
                System.err.println("Error: Missing required environment " +
                        "variables.");
                System.err.println("Please set: DB_HOST, DB_PORT, DB_NAME, " +
                        "DB_USER, DB_PASSWORD");
                return;
            }

            connection = createConnection(DB_URL, DB_USER, DB_PASSWORD);

            if (connection == null) {
                System.err.println("Failed to establish database connection.");
                return;
            }

            boolean running = true;

            if (DB_HOST == null || DB_PORT == null || DB_NAME == null ||
                    DB_USER == null || DB_PASSWORD == null) {
                System.err.println("Error: Missing required environment " +
                        "variables.");
                System.err.println("Please set: DB_HOST, DB_PORT, DB_NAME, " +
                        "DB_USER, DB_PASSWORD");
                return;
            }
            while (running) {
                System.out.print("""
            
        1. View a specific table from the database.
        2. See categorized carbon emission of a user. (DQL)
        3. Insert a new user. (DML)
        4. See the total carbon emission of a user. (Stored Procedure)
        5. Generate User Sustainability Report. (New Stored Procedure)
        6. Check/Award an Achievement. (New Stored Procedure)
        7. View Friends Leaderboard. (New Stored Procedure)
        8. Delete a user.
        9. Exit the program.

        Choose a menu option from above: """);

                int choice = getUserInt(scanner, 1, 9);

                switch (choice) {
                    case 1 -> viewSpecificTable(connection, scanner);
                    case 2 -> seeCategorizedEmission(connection, scanner);
                    case 3 -> insertUser(connection, scanner);
                    case 4 -> seeTotalEmission(connection, scanner);
                    case 5 -> generateReport(connection, scanner);
                    case 6 -> checkAndAward(connection, scanner);
                    case 7 -> showLeaderboard(connection, scanner);
                    case 8 -> deleteUser(connection, scanner);
                    case 9 -> {
                        running = false;
                        System.out.println("Exiting...");
                    }
                }
            }
        } finally {
            if (connection != null && !connection.isClosed()) {
                connection.close();
            }
            scanner.close();
        }
    }

    private static void viewSpecificTable(Connection connection,
                                          Scanner scanner) {
        try {
            DatabaseMetaData metaData = connection.getMetaData();
            ArrayList<String> tableNames = new ArrayList<>();
            int tableCount = 0;

            try (ResultSet tables = metaData.getTables(DB_USER, null, "%",
                    new String[]{"TABLE"})) {
                System.out.println("\nTables in the database are:");
                System.out.println("-----------------------------");

                while (tables.next()) {
                    String tableName = tables.getString("TABLE_NAME");
                    tableNames.add(tableName);
                    System.out.println(++tableCount + ". " + tableName);
                }
            }

            if (tableCount == 0) {
                System.out.println("No tables found in the database.");
                return;
            }

            System.out.println("\nTo view one of the tables, please enter " +
                    "the index of the table:");
            int tableIndex = getUserInt(scanner, 1, tableCount);

            String selectedTable = tableNames.get(tableIndex - 1);

            if (!isValidTableName(selectedTable)) {
                System.out.println("Error: Access to this table is not " +
                        "allowed.");
                return;
            }

            try (PreparedStatement prepStatement =
                         connection.prepareStatement("SELECT" +
                                 " * FROM " + selectedTable);
                 ResultSet rs = prepStatement.executeQuery()) {
                showRSAsTable(rs);
            }
        } catch (SQLException e) {
            System.err.println("Error retrieving table data: " + e.getMessage());
        }
    }

    private static boolean isValidTableName(String tableName) {
        return ALLOWED_TABLES.contains(tableName);
    }

    private static void seeCategorizedEmission(Connection connection,
                                               Scanner scanner) {
        try {
            System.out.print("\nEnter the UserID to view their categorized " +
                    "carbon emission: ");
            int userID = getUserInt(scanner, 1, Integer.MAX_VALUE);

            String query = """
                    SELECT
                        u.UserID,
                        u.Name,
                        IFNULL(SUM(e.CarbonEmission), 0) AS ElectricityEmission,
                        IFNULL(SUM(t.CarbonEmission), 0) AS TransportationEmission,
                        IFNULL(SUM(w.CarbonEmission), 0) AS WaterEmission,
                        IFNULL(SUM(g.CarbonEmission), 0) AS WasteEmission
                    FROM User u
                    LEFT JOIN ElectricityUsage e ON u.UserID = e.UserID
                    LEFT JOIN Transportation t ON u.UserID = t.UserID
                    LEFT JOIN WaterUsage w ON u.UserID = w.UserID
                    LEFT JOIN WasteGeneration g ON u.UserID = g.UserID
                    WHERE u.UserID = ?
                    GROUP BY u.UserID, u.Name;
                    """;

            try (PreparedStatement prepStatement =
                         connection.prepareStatement(query)) {
                prepStatement.setInt(1, userID);

                try (ResultSet rs = prepStatement.executeQuery()) {
                    if (rs.next()) {
                        System.out.println("\nEmission Breakdown for User: " +
                                rs.getString("Name"));
                        System.out.printf("Electricity: %.2f kg CO2%n",
                                rs.getDouble("ElectricityEmission"));
                        System.out.printf("Transportation: %.2f kg CO2%n",
                                rs.getDouble("TransportationEmission"));
                        System.out.printf("Water: %.2f kg CO2%n",
                                rs.getDouble("WaterEmission"));
                        System.out.printf("Waste: %.2f kg CO2%n",
                                rs.getDouble("WasteEmission"));
                    } else {
                        System.out.println("No emissions data found for " +
                                "User ID: " + userID);
                    }
                }
            }
        } catch (SQLException e) {
            System.err.println("Error retrieving emission data: " +
                    e.getMessage());
        }
    }

    private static void insertUser(Connection connection, Scanner scanner) {
        try {
            System.out.print("\nEnter name: ");
            String name = scanner.nextLine().trim();
            if (!isValidName(name)) {
                System.out.println("Invalid name. Please enter a non-empty " +
                        "name up to 100 characters.");
                return;
            }

            System.out.print("Enter email: ");
            String email = scanner.nextLine().trim();
            if (!isValidEmail(email)) {
                System.out.println("Invalid email. Please enter a valid " +
                        "email address.");
                return;
            }

            System.out.print("Enter location: ");
            String location = scanner.nextLine().trim();

            try (PreparedStatement prepStatement = connection.prepareStatement(
                    "INSERT INTO User (Name, Email, Location) " +
                            "VALUES (?, ?, ?)")) {
                prepStatement.setString(1, name);
                prepStatement.setString(2, email);
                prepStatement.setString(3, location);

                if (prepStatement.executeUpdate() > 0) {
                    System.out.println("Success! New user inserted.");
                } else {
                    System.out.println("Failed to insert new user.");
                }
            }
        } catch (SQLException e) {
            System.err.println("Database error: " + e.getMessage());
        }
    }

    private static void seeTotalEmission(Connection connection,
                                         Scanner scanner) {
        try {
            System.out.print("\nEnter the UserID to view their total carbon " +
                    "emission: ");
            int userID = getUserInt(scanner, 1, Integer.MAX_VALUE);

            try (CallableStatement callStatement =
                         connection.prepareCall("{ CALL " +
                                 "CalculateTotalEmission(?, ?) }")) {
                callStatement.setInt(1, userID);
                callStatement.registerOutParameter(2, Types.DECIMAL);
                callStatement.execute();

                double totalEmission = callStatement.getDouble(2);
                System.out.printf("\n>> Total carbon emission for User " +
                        "ID %d: %.2f kg CO2%n", userID, totalEmission);
            }
        } catch (SQLException e) {
            System.err.println("Error retrieving total emission: " +
                    e.getMessage());
        }
    }

    private static void generateReport(Connection connection, Scanner scanner) {
        try {
            System.out.print("\nEnter UserID for the report: ");
            int userID = getUserInt(scanner, 1, Integer.MAX_VALUE);

            System.out.print("Enter Start Date (YYYY-MM-DD): ");
            String startDate = getValidDate(scanner);
            if (startDate == null) return;

            System.out.print("Enter End Date (YYYY-MM-DD): ");
            String endDate = getValidDate(scanner);
            if (endDate == null) return;

            try (CallableStatement callableStatement =
                         connection.prepareCall("{ CALL" +
                                 " GenerateUserReport(?, ?, ?) }")) {
                callableStatement.setInt(1, userID);
                callableStatement.setString(2, startDate);
                callableStatement.setString(3, endDate);

                System.out.println("\nGenerating report for User " + userID +
                        " from " + startDate + " to " + endDate + "...");
                try (ResultSet rs = callableStatement.executeQuery()) {
                    showRSAsTable(rs);
                }
            }
        } catch (SQLException e) {
            System.err.println("Error generating report: " + e.getMessage());
        }
    }

    private static void checkAndAward(Connection connection, Scanner scanner) {
        try {
            System.out.print("\nEnter UserID to check for achievement: ");
            int userID = getUserInt(scanner, 1, Integer.MAX_VALUE);

            System.out.print("Enter AchievementID to check: ");
            int achievementID = getUserInt(scanner, 1, Integer.MAX_VALUE);

            try (CallableStatement callableStatement =
                         connection.prepareCall("{ CALL" +
                                 " CheckAndAwardAchievement(?, ?, ?) }")) {
                callableStatement.setInt(1, userID);
                callableStatement.setInt(2, achievementID);
                callableStatement.registerOutParameter(3, Types.VARCHAR);

                callableStatement.execute();

                String message = callableStatement.getString(3);
                System.out.println("\n>> Result: " + message);
            }
        } catch (SQLException e) {
            System.err.println("Error checking for achievement: " +
                    e.getMessage());
        }
    }

    private static void showLeaderboard(Connection connection, Scanner scanner) {
        try {
            System.out.print("\nEnter your UserID to see the friends " +
                    "leaderboard: ");
            int userID = getUserInt(scanner, 1, Integer.MAX_VALUE);

            try (CallableStatement callableStatement =
                         connection.prepareCall("{ CALL" +
                                 " GenerateFriendsLeaderboard_Direct(?) }")) {
                callableStatement.setInt(1, userID);

                System.out.println("\nGenerating friends leaderboard for " +
                        "User " + userID + "...");
                try (ResultSet rs = callableStatement.executeQuery()) {
                    showRSAsTable(rs);
                }
            }
        } catch (SQLException e) {
            System.err.println("Error generating leaderboard: " +
                    e.getMessage());
        }
    }

    private static void deleteUser(Connection connection, Scanner scanner) {
        try {
            System.out.print("\nEnter the UserID to delete them from the system: ");
            int userID = getUserInt(scanner, 1, Integer.MAX_VALUE);

            try (PreparedStatement ps = connection.prepareStatement("DELETE " +
                    "FROM User WHERE UserID = ?")) {
                ps.setInt(1, userID);
                if (ps.executeUpdate() > 0) {
                    System.out.println("Success! User " + userID +
                            " and all associated data have been deleted.");
                } else {
                    System.out.println("User with ID " + userID +
                            " not found.");
                }
            }
        } catch (SQLException e) {
            System.err.println("Error deleting user: " + e.getMessage());
        }
    }

    private static String getValidDate(Scanner scanner) {
        DateTimeFormatter formatter = DateTimeFormatter.ofPattern("yyyy-MM-dd");
        while (true) {
            try {
                String dateStr = scanner.nextLine().trim();
                LocalDate.parse(dateStr, formatter);
                return dateStr;
            } catch (DateTimeParseException e) {
                System.out.print("Invalid date format. Please enter date as " +
                        "YYYY-MM-DD: ");
            }
        }
    }
}