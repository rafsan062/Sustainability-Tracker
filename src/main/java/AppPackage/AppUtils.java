package AppPackage;

import java.sql.*;
import java.util.ArrayList;
import java.util.List;
import java.util.Scanner;
import java.util.regex.Pattern;

import de.vandermeer.asciitable.AsciiTable;
import de.vandermeer.asciitable.CWC_LongestWord;
import de.vandermeer.skb.interfaces.transformers.textformat.TextAlignment;

public class AppUtils
{
    public static int getUserInt(Scanner scanner, int min, int max)
    {
        int choice = -1;
        while (choice < min || choice > max) {
            try
            {
                System.out.print("\nEnter a number between " + min + " and " +
                        max + ": ");
                choice = Integer.parseInt(scanner.nextLine());
                if (choice < min || choice > max)
                {
                    System.out.println("Invalid choice. Please try again.");
                }
            }
            catch (NumberFormatException e)
            {
                System.out.println("Invalid input. Please enter a valid " +
                        "number.");
            }
        }
        return choice;
    }

    public static Connection createConnection
            (String dbUrl, String user, String password) throws SQLException
    {
        try
        {
            System.out.println("Loading driver...");
            Class.forName("com.mysql.cj.jdbc.Driver");
            System.out.println("Driver loaded successfully.");
        }
        catch (ClassNotFoundException e)
        {
            System.err.println("Error loading driver: " + e.getMessage());
            e.printStackTrace();
            throw new SQLException("Driver not found", e);
        }
        System.out.println("Attempting connection...");
        return DriverManager.getConnection(dbUrl, user, password);
    }

    public static void displayTable(String[] headers, List<String[]> data)
    {
        // Create new ASCII table instance
        AsciiTable at = new AsciiTable();

        // Add top border
        at.addRule();

        // Add headers with center alignment
        at.addRow((Object[]) headers).setTextAlignment(TextAlignment.CENTER);

        // Add separator between headers and data
        at.addRule();

        // Add each row of data
        for (String[] row : data)
        {
            at.addRow((Object[]) row);
            // Uncomment the following line to add rules between rows
            // at.addRule();
        }

        // Add bottom border
        at.addRule();

        // Configure table formatting
        at.getContext().setWidth(120);    // Set fixed table width
        at.setPaddingLeftRight(1);        // Add padding around cell content
        at.setTextAlignment(TextAlignment.LEFT);  // Left-align data cells

        // Configure column width calculator
        CWC_LongestWord cwc = new CWC_LongestWord();
        at.getRenderer().setCWC(cwc);

        // Render and display the table
        String renderedTable = at.render();
        if (renderedTable != null && !renderedTable.isEmpty())
        {
            System.out.println(renderedTable);
        }
        else
        {
            System.out.println("No data to display or error in rendering " +
                    "table.");
        }
    }

    public static void showRSAsTable(ResultSet rs) {
        try
        {
            ResultSetMetaData metaData = rs.getMetaData();
            int columnCount = metaData.getColumnCount();

            String[] headers = getColumnHeaders(metaData, columnCount);
            List<String[]> data = getResultSetData(rs, columnCount);

            displayTable(headers, data);
        }
        catch (SQLException e)
        {
            System.err.println("Error: " + e.getMessage());
            e.printStackTrace();
        }
    }

    public static String[] getColumnHeaders(
            ResultSetMetaData metaData, int columnCount) throws SQLException {
        // Create array to store column names
        String[] headers = new String[columnCount];
        // Iterate through columns (note: SQL columns are 1-indexed)
        for (int i = 1; i <= columnCount; i++) {
            headers[i-1] = metaData.getColumnName(i);
        }
        return headers;
    }

    public static List<String[]> getResultSetData(ResultSet rs, int columnCount) throws SQLException {
        List<String[]> data = new ArrayList<>();
        // Iterate through each row in the ResultSet
        while (rs.next()) {
            String[] row = new String[columnCount];
            // Process each column in the current row
            for (int i = 1; i <= columnCount; i++) {
                String value = rs.getString(i);
                // Handle null and empty values with descriptive placeholders
                row[i-1] = value == null ? "NULL" : value.isEmpty() ? "(empty)" : value;
            }
            data.add(row);
        }
        return data;
    }

    public static boolean isValidName(String name) {
        return name != null && !name.trim().isEmpty() && name.length() <= 100;
    }

    public static boolean isValidEmail(String email) {
        String emailRegex = "^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$";
        return email != null && Pattern.matches(emailRegex, email)
                && email.length() <= 100;
    }
}
