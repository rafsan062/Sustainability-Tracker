DROP DATABASE IF EXISTS Project;
-- Create a databse for the project
CREATE DATABASE Project;
USE Project;

-- Create Table: User
CREATE TABLE User (
	UserID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    Name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    Location VARCHAR(100),
    AccountCreatedOn TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create Table: ElectricityUsage
CREATE TABLE ElectricityUsage (
    ElectricityLogID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    UserID INT UNSIGNED NOT NULL,
    LogDate DATE NOT NULL,
    ElectricityUsed DECIMAL(10, 2) NOT NULL,
    RenewablePercentage DECIMAL(5, 2) DEFAULT 0.0,
    CarbonEmission DECIMAL(10, 2),
    FOREIGN KEY (UserID) REFERENCES User(UserID)
		ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- Create Table: Transportation
CREATE TABLE Transportation (
    TransportLogID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    UserID INT UNSIGNED NOT NULL,
    LogDate DATE NOT NULL,
    ModeOfTransport CHAR(8) NOT NULL,
    DistanceTraveled DECIMAL(10, 2) NOT NULL,
    CarbonEmission DECIMAL(10, 2),
    FOREIGN KEY (UserID) REFERENCES User(UserID)
		ON DELETE CASCADE
		ON UPDATE CASCADE,
	CONSTRAINT chk_ModeOfTransport CHECK(
		ModeOfTransport IN(
			'Car',
            'Bus',
            'Bike',
            'Train',
            'Walking',
            'Airplane'
		)
	)
);

-- Create Table: WasteGeneration
CREATE TABLE WasteGeneration (
    WasteLogID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    UserID INT UNSIGNED NOT NULL,
    LogDate DATE NOT NULL,
    WasteType CHAR(7) NOT NULL,
    WasteAmount DECIMAL(10, 2) NOT NULL,
    CarbonEmission DECIMAL(10, 2),
    FOREIGN KEY (UserID) REFERENCES User(UserID)
		ON DELETE CASCADE
		ON UPDATE CASCADE,
    CONSTRAINT chk_WasteType CHECK (
		WasteType IN (
			'Plastic',
            'Organic',
            'Paper',
            'Glass',
            'Metal',
            'Mixed'
		)
	)
);

-- Create Table: WaterUsage
CREATE TABLE WaterUsage (
    WaterLogID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    UserID INT UNSIGNED NOT NULL,
    LogDate DATE NOT NULL,
    AmountWaterUsed DECIMAL(10, 2) NOT NULL,
    CarbonEmission DECIMAL(10, 2),
    FOREIGN KEY (UserID) REFERENCES User(UserID)
		ON DELETE CASCADE
		ON UPDATE CASCADE
);

-- Create Table: Achievement
CREATE TABLE Achievement (
    AchievementID INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    AchievementName VARCHAR(100) NOT NULL,
    AchievementCategory VARCHAR(20) NOT NULL,
    AchievementDescription TEXT,
    Threshold DECIMAL(10, 2) NOT NULL,
    CONSTRAINT chk_AchievementCategory CHECK (
		AchievementCategory IN (
			'Electricity',
            'Water',
            'Transportation',
            'Waste',
            'Carbon Emission'
		)
	)
);

-- Create Table: UserAchievement
CREATE TABLE UserAchievement (
    UserID INT UNSIGNED NOT NULL,
    AchievementID INT UNSIGNED NOT NULL,
    AchievementDate DATE NOT NULL,
    PRIMARY KEY (UserID, AchievementID),
    FOREIGN KEY (UserID) REFERENCES User(UserID)
		ON DELETE CASCADE
		ON UPDATE CASCADE,
    FOREIGN KEY (AchievementID) REFERENCES Achievement(AchievementID)
		ON DELETE RESTRICT
		ON UPDATE CASCADE
);



-- Create Table: Friendship (Models a many-to-many relationship between Users)
CREATE TABLE Friendship (
    -- UserID1 will always be the user with the lower ID to prevent duplicates
    UserID1 INT UNSIGNED NOT NULL,
    -- UserID2 will always be the user with the higher ID
    UserID2 INT UNSIGNED NOT NULL,
    FriendReqStatus CHAR(8) NOT NULL DEFAULT 'Pending',
    AcceptanceDate DATE,

    -- The primary key is the combination of both user IDs, ensuring each friendship is unique
    PRIMARY KEY (UserID1, UserID2),

    -- Foreign key links to the User table. If a user is deleted, their friendships are automatically removed.
    FOREIGN KEY (UserID1) REFERENCES User(UserID) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (UserID2) REFERENCES User(UserID) ON DELETE CASCADE ON UPDATE CASCADE,

    -- This constraint ensures we can't have duplicate friendships like (1, 2) and (2, 1)
    CONSTRAINT chk_user_order CHECK (UserID1 < UserID2),

    -- This constraint ensures the status is one of the allowed values
    CONSTRAINT chk_FriendReqStatus CHECK (FriendReqStatus IN ('Pending', 'Accepted', 'Rejected'))
);


-- Stored Procedure for ElectricityUsage log
DELIMITER |
CREATE PROCEDURE InsertElectricityLog(
    IN newUserID INT UNSIGNED,
    IN newLogDate DATE,
    IN newElectricityUsed DECIMAL(10, 2),
    IN newRenewablePercentage DECIMAL(5, 2)
)
BEGIN
	DECLARE newCarbonEmission DECIMAL (10,2);

    /*
    According to the U.S. Environmental Protection Agency (EPA),
    the average carbon intensity of electricity in the US is
    approximately 0.4 kg CO₂ per kWh.

    Calculate the carbon emission amount using it.
    */
    SET newCarbonEmission =
		newElectricityUsed * 0.4 * (1 - (newRenewablePercentage / 100));

	-- Insert into ElectricityUsage table
    INSERT INTO ElectricityUsage (
        UserID,
        LogDate,
        ElectricityUsed,
        RenewablePercentage,
        CarbonEmission
    ) VALUES (
        newUserID,
        newLogDate,
        newElectricityUsed,
        newRenewablePercentage,
        newCarbonEmission
    );
END;
|
DELIMITER ;


-- Stored Procedure for Transportation log
DELIMITER |
CREATE PROCEDURE InsertTransportationLog(
    IN newUserID INT UNSIGNED,
    IN newLogDate DATE,
    IN newModeOfTransport CHAR(8),
    IN newDistanceTraveled DECIMAL(10, 2) -- Distance in miles
)
BEGIN
    DECLARE newCarbonEmission DECIMAL(10, 2);

    /*
    Carbon emission factors (kg CO₂ per km):
    - Car: 0.21 (average for gasoline cars, for electric cars use electricity table)
    - Bus: 0.10
    - Bike: 0.00 (negligible)
    - Train: 0.04
    - Walking: 0.00 (negligible)
    - Airplane: 0.25 (average for economy class)

    The input distance is in miles, so convert it to kilometers
    using the conversion factor: 1 mile = 1.60934 km
    (The data is collected from various sources).
    */

    SET newCarbonEmission = CASE newModeOfTransport
        WHEN 'Car' THEN newDistanceTraveled * 1.60934 * 0.21
        WHEN 'Bus' THEN newDistanceTraveled * 1.60934 * 0.10
        WHEN 'Bike' THEN 0.00
        WHEN 'Train' THEN newDistanceTraveled * 1.60934 * 0.04
        WHEN 'Walking' THEN 0.00
        WHEN 'Airplane' THEN newDistanceTraveled * 1.60934 * 0.25
        ELSE NULL -- Handle unexpected modes of transport
    END;

    -- Insert into Transportation table
    INSERT INTO Transportation (
        UserID,
        LogDate,
        ModeOfTransport,
        DistanceTraveled,
        CarbonEmission
    ) VALUES (
        newUserID,
        newLogDate,
        newModeOfTransport,
        newDistanceTraveled,
        newCarbonEmission
    );
END;
|
DELIMITER ;

-- Stored Procedure for WaterUsage log
DELIMITER |
CREATE PROCEDURE InsertWaterUsageLog(
    IN newUserID INT UNSIGNED,
    IN newLogDate DATE,
    IN newAmountWaterUsed DECIMAL(10, 2) -- Amount in gallons
)
BEGIN
    DECLARE newCarbonEmission DECIMAL(10, 2);

    /*
    Carbon emission factor for water usage:
    - Supply and treatment: ~0.00018 kg CO₂ per liter
    - Wastewater treatment: ~0.00021 kg CO₂ per liter
    - Combined factor: ~0.00039 kg CO₂ per liter

    The input is in gallons. Convert gallons to liters using 1 gallon = 3.78541 liters.
    Calculate carbon emissions accordingly.
    */
    SET newCarbonEmission =
        newAmountWaterUsed * 3.78541 * 0.00039;

    -- Insert into WaterUsage table
    INSERT INTO WaterUsage (
        UserID,
        LogDate,
        AmountWaterUsed,
        CarbonEmission
    ) VALUES (
        newUserID,
        newLogDate,
        newAmountWaterUsed,
        newCarbonEmission
    );
END;
|
DELIMITER ;

-- Stored Procedure for WasteGeneration log
DELIMITER |
CREATE PROCEDURE InsertWasteLog(
    IN newUserID INT UNSIGNED,
    IN newLogDate DATE,
    IN newWasteType CHAR(7),
    IN newWasteAmount DECIMAL(10, 2)
)
BEGIN
    DECLARE newCarbonEmission DECIMAL(10, 2);

    /*
    Carbon emission factors (kg CO₂ per lb):
    - Plastic: 6.0
    - Organic: 0.25
    - Paper: 3.5
    - Glass: 0.2
    - Metal: 4.0
    - Mixed: 5.0

    (Collected from various sources)
    */
    SET newCarbonEmission = CASE newWasteType
        WHEN 'Plastic' THEN newWasteAmount * 6.0
        WHEN 'Organic' THEN newWasteAmount * 0.25
        WHEN 'Paper' THEN newWasteAmount * 3.5
        WHEN 'Glass' THEN newWasteAmount * 0.2
        WHEN 'Metal' THEN newWasteAmount * 4.0
        WHEN 'Mixed' THEN newWasteAmount * 5.0
        ELSE NULL -- Handle unexpected waste types
    END;

    -- Insert into WasteGeneration table
    INSERT INTO WasteGeneration (
        UserID,
        LogDate,
        WasteType,
        WasteAmount,
        CarbonEmission
    ) VALUES (
        newUserID,
        newLogDate,
        newWasteType,
        newWasteAmount,
        newCarbonEmission
    );
END;
|
DELIMITER ;


-- Adding dummy data for testing: User
INSERT INTO User (Name, Email, Location)
VALUES
	('Max Thompson', 'max.thompson@test.com', 'Seattle'),
	('Alex Clark', 'alex.clark@test.com', 'Phoenix'),
	('Adam Cox', 'adams.cox@test.com', 'Las Vegas'),
	('Phoenix Scott', 'phoenix.scott@test.com', 'Portland'),
	('Alice Lux', 'alice.lux@test.com', 'New York'),
	('Rachel Perez', 'rachel.perez@test.com', 'Orlando'),
	('Felix Miller', 'felix.miller@test.com', 'Miami'),
	('Axel White', 'axel.white@test.com', 'Austin'),
	('Alexis Smith', 'alexis.smith@test.com', 'Los Angeles'),
	('Lexi Walker', 'lexi.walker@test.com', 'Boston');

-- Adding data for testing: ElectricityUsage using Stored Procedure
CALL InsertElectricityLog(1, '2023-01-15', 12.50, 60.00);
CALL InsertElectricityLog(2, '2023-02-10', 9.50, 40.00);
CALL InsertElectricityLog(3, '2023-02-15', 15.75, 20.00);
CALL InsertElectricityLog(4, '2023-03-05', 20.00, 30.00);
CALL InsertElectricityLog(5, '2023-04-12', 18.00, 20.00);
CALL InsertElectricityLog(6, '2023-05-01', 9.00, 100.00);
CALL InsertElectricityLog(7, '2023-06-10', 22.00, 0.00);
CALL InsertElectricityLog(8, '2023-06-25', 17.50, 60.00);
CALL InsertElectricityLog(9, '2023-07-15', 19.00, 10.00);
CALL InsertElectricityLog(10, '2023-08-05', 8.00, 100.00);
CALL InsertElectricityLog(1, '2023-11-06', 10.00, 50.00);
CALL InsertElectricityLog(1, '2023-11-07', 8.00, 60.00);
CALL InsertElectricityLog(1, '2023-11-08', 12.00, 70.00);
CALL InsertElectricityLog(1, '2023-11-09', 5.00, 80.00);
CALL InsertElectricityLog(1, '2023-11-10', 6.00, 60.00);
CALL InsertElectricityLog(1, '2023-11-11', 4.00, 50.00);
CALL InsertElectricityLog(1, '2023-11-12', 3.00, 70.00);

-- Adding data for testing: Transportation using Stored Procedure
CALL InsertTransportationLog(1, '2023-01-20', 'Car', 20.00);
CALL InsertTransportationLog(2, '2023-02-12', 'Bus', 15.00);
CALL InsertTransportationLog(3, '2023-02-18', 'Bike', 25.00);
CALL InsertTransportationLog(4, '2023-03-10', 'Train', 30.00);
CALL InsertTransportationLog(5, '2023-04-15', 'Walking', 5.00);
CALL InsertTransportationLog(6, '2023-05-05', 'Airplane', 500.00);
CALL InsertTransportationLog(7, '2023-06-12', 'Bus', 20.00);
CALL InsertTransportationLog(8, '2023-06-30', 'Bike', 15.00);
CALL InsertTransportationLog(9, '2023-07-20', 'Train', 250.00);
CALL InsertTransportationLog(10, '2023-08-10', 'Walking', 6.00);

-- Adding data for testing: WasteGeneration using Stored Procedure
CALL InsertWasteLog(1, '2023-01-25', 'Plastic', 5.00);
CALL InsertWasteLog(2, '2023-02-14', 'Mixed', 7.00);
CALL InsertWasteLog(3, '2023-02-20', 'Paper', 2.00);
CALL InsertWasteLog(4, '2023-03-12', 'Mixed', 8.50);
CALL InsertWasteLog(5, '2023-04-18', 'Glass', 5.00);
CALL InsertWasteLog(6, '2023-05-08', 'Mixed', 6.00);
CALL InsertWasteLog(7, '2023-06-15', 'Organic', 3.50);
CALL InsertWasteLog(8, '2023-07-01', 'Mixed', 9.00);
CALL InsertWasteLog(9, '2023-07-22', 'Metal', 1.00);
CALL InsertWasteLog(10, '2023-08-12', 'Mixed', 4.00);
CALL InsertWasteLog(1, '2023-09-01', 'Mixed', 12.00);
CALL InsertWasteLog(2, '2023-09-10', 'Plastic', 5.00);
CALL InsertWasteLog(3, '2023-10-05', 'Glass', 2.50);
CALL InsertWasteLog(4, '2023-10-20', 'Mixed', 8.00);
CALL InsertWasteLog(5, '2023-11-01', 'Organic', 2.00);
CALL InsertWasteLog(6, '2023-11-10', 'Mixed', 5.00);
CALL InsertWasteLog(7, '2023-11-20', 'Paper', 1.00);
CALL InsertWasteLog(8, '2023-11-25', 'Mixed', 3.00);
CALL InsertWasteLog(9, '2023-12-05', 'Mixed', 2.00);
CALL InsertWasteLog(10, '2023-12-15', 'Metal', 2.00);

-- Adding data for testing: WaterUsage using Stored Procedure
CALL InsertWaterUsageLog(1, '2023-01-28', 5.00);
CALL InsertWaterUsageLog(2, '2023-02-16', 7.50);
CALL InsertWaterUsageLog(5, '2023-02-22', 20.00);
CALL InsertWaterUsageLog(4, '2023-03-14', 80.00);
CALL InsertWaterUsageLog(5, '2023-04-20', 45.00);
CALL InsertWaterUsageLog(3, '2023-05-10', 5.00);
CALL InsertWaterUsageLog(7, '2023-06-18', 12.00);
CALL InsertWaterUsageLog(2, '2023-07-03', 17.00);
CALL InsertWaterUsageLog(9, '2023-07-25', 60.00);
CALL InsertWaterUsageLog(1, '2023-08-15', 40.00);


-- Adding dummy data for testing: Achievement
INSERT INTO Achievement (AchievementName, AchievementCategory, AchievementDescription, Threshold)
VALUES
('Weekly Electricity Saver', 'Electricity', 'Consume less than 50 kWh of electricity in a week.', 50.00),
('Monthly Electricity Saver', 'Electricity', 'Consume less than 200 kWh of electricity in a month.', 200.00),
('Yearly Electricity Saver', 'Electricity', 'Consume less than 2400 kWh of electricity in a year.', 2400.00),
('Weekly Water Saver', 'Water', 'Use less than 100 gallons of water in a week.', 100.00),
('Monthly Water Saver', 'Water', 'Use less than 400 gallons of water in a month.', 400.00),
('Yearly Water Saver', 'Water', 'Use less than 4800 gallons of water in a year.', 4800.00),
('Weekly Eco Traveler', 'Transportation', 'Travel less than 100 km with non-eco-friendly modes in a week.', 100.00),
('Monthly Eco Traveler', 'Transportation', 'Travel less than 400 km with non-eco-friendly modes in a month.', 400.00),
('Yearly Eco Traveler', 'Transportation', 'Travel less than 4800 km with non-eco-friendly modes in a year.', 4800.00),
('Weekly Waste Minimalist', 'Waste', 'Generate less than 10 lb of waste in a week.', 10.00),
('Monthly Waste Minimalist', 'Waste', 'Generate less than 40 lb of waste in a month.', 40.00),
('Yearly Waste Minimalist', 'Waste', 'Generate less than 480 lb of waste in a year.', 480.00),
('Weekly Carbon Neutral', 'Carbon Emission', 'Emit less than 20 kg of CO2 in a week.', 20.00),
('Monthly Carbon Neutral', 'Carbon Emission', 'Emit less than 80 kg of CO2 in a month.', 80.00),
('Yearly Carbon Neutral', 'Carbon Emission', 'Emit less than 960 kg of CO2 in a year.', 960.00);

-- Adding dummy data for testing: UserAchievement
INSERT INTO UserAchievement (UserID, AchievementID, AchievementDate)
VALUES
	(1, 1, '2023-11-12');

-- Adding dummy data for testing: Friendship (NEW, SIMPLIFIED INSERTS)
INSERT INTO Friendship (UserID1, UserID2, FriendReqStatus, AcceptanceDate)
VALUES
    -- Note: The user with the lower ID must always be UserID1
    (1, 2, 'Accepted', '2023-01-05'),
    (3, 4, 'Pending', NULL),
    (5, 6, 'Rejected', NULL),
    (7, 8, 'Accepted', '2023-02-14'),
    (9, 10, 'Pending', NULL),
    (2, 3, 'Accepted', '2023-03-01'),
    (4, 5, 'Accepted', '2023-03-15'),
    (1, 10, 'Accepted', '2023-04-01'),
    (6, 7, 'Rejected', NULL); -- Example for a rejected status