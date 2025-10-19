# Personal Sustainability Tracker

A comprehensive, Java-based console application for tracking personal carbon 
emissions. Users can log daily activities (electricity, transportation, etc.)
, with the system calculating and storing the associated carbon footprint in 
a robust MySQL database backend.

The project showcases a complete development lifecycle from database design 
and normalization to backend application development and the 
implementation of advanced SQL features.

## Key Features

*   **Normalized Database Schema (3NF):** Designed and implemented a 
    relational database from scratch, including the correct modeling of 
    many-to-many relationships.
*   **Advanced Stored Procedures:** Authored complex stored procedures to 
    encapsulate all core business logic on the database server, including:
    *   An automated achievement-awarding system.
    *   A dynamic user report generator for specific date ranges.
    *   A "friends leaderboard" for social comparison.
*   **Secure Backend Application:** Developed a menu-driven Java application 
    using JDBC for all database interactions.
*   **SQL Injection Prevention:** All queries are parameterized using 
    `PreparedStatement` and `CallableStatement` to ensure application security.
*   **Transaction Management:** The application correctly handles critical 
    operations to ensure data integrity.

## Database Schema

![ER Diagram](ER_Diagram.png)

## Technologies Used

*   **Backend:** Java
*   **Database:** MySQL
*   **Core Concepts:** Relational Database Design (3NF), SQL, JDBC, Stored Procedures, Transactions, Database Security

## How to Run

1.  **Prerequisites:** Java JDK 11+, MySQL Server.
2.  **Clone the Repository:** `git clone <your-repo-link>`
3.  **Database Setup:**
    *   Create a new database in MySQL.
    *   Execute the `sql/setup.sql` script to create all tables and insert dummy data.
    *   Execute the `sql/stored_procedures.sql` script to register all stored procedures.
4.  **Configure Credentials:** The Java application uses environment variables for database credentials (`cpsc5021_name` and `cpsc5021_password`). Please set these up in your local environment.
5.  **Build & Run:** The project is built with Gradle.
    *   `gradle build`
    *   `gradle run`