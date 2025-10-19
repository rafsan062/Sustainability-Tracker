plugins {
    // Apply the application plugin
    application
}


application {
    // Define the main class for the application.
    mainClass.set("AppPackage.App")
}


repositories {
    mavenCentral()
}

dependencies {
    // Add MySQL JDBC Connector
    implementation("mysql:mysql-connector-java:8.0.33")

    // Add ASCII Table dependency
    implementation("de.vandermeer:asciitable:0.3.2")

    testImplementation(platform("org.junit:junit-bom:5.10.0"))
    testImplementation("org.junit.jupiter:junit-jupiter")
}


tasks.test {
    useJUnitPlatform()
}