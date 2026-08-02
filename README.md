
# Sustainable Manager Suite

This project represents a multi-stage development effort to create a robust sustainability tracking tool, evolving from a terminal-based utility to a full-featured graphical application.

---

## Phase 1: Sustainable Product Manager (CLI)

The initial phase focused on building the core logic and data management structures using the Dart SDK.

### How to Use (CLI)
1. **Prerequisites**: Ensure the Dart SDK is installed and configured in your system path.
2. **Navigation**: Open your terminal and navigate to the CLI project directory.
3. **Execution**: Run the command `dart run bin/main.dart`.
4. **Interaction**: Follow the on-screen menu prompts to:
   * Add new products with environmental impact data.
   * View the existing inventory.
   * Search for specific items by name.
   * Delete records from the local database.

### Technical Concepts Applied
* **CRUD Logic**: Implementation of Create, Read, Update, and Delete operations.
* **Asynchronous Programming**: Utilizing `async` and `await` for non-blocking File I/O operations.
* **JSON Serialization**: Using `dart:convert` to map Dart objects to JSON format for local storage.
* **Data Validation**: Implementing Regular Expressions (RegExp) to sanitize user input and ensure data integrity.

---

## Phase 2: Sustainable Manager (Flutter GUI)

The second phase involved migrating the established logic into a cross-platform framework to provide a modern User Interface (UI).

### How to Use (Flutter)
1. **Prerequisites**: Ensure the Flutter SDK is installed and `flutter doctor` reports no issues.
2. **Setup**: Run `flutter pub get` in the project root to install necessary packages (fl_chart, pdf, etc.).
3. **Execution**: Launch the application using `flutter run -d chrome` (for web) or `flutter run` (for mobile).
4. **Operation**:
   * **Dashboard**: View your daily carbon impact via the dynamic Pie Chart.
   * **Entries**: Use the input form to log activities. If a value exceeds your set limit, a mitigation tip will appear.
   * **Settings**: Click the gear icon to set your custom category thresholds and enter your user identity.
   * **Reporting**: Click the PDF icon to generate a formal report.

### Technical Concepts Applied
* **State Management**: Using `StatefulWidget` and `setState` to provide a reactive user experience.
* **Data Visualization**: Implementing `fl_chart` to render numerical data into interactive Pie Charts.
* **Persistence**: Utilizing `SharedPreferences` for light-weight, persistent key-value storage.
* **Document Services**: Integrating the `pdf` and `printing` libraries for coordinate-based document generation.
* **Identity Mapping**: Linking user-specific metadata (Name/ID) to generated outputs.

---

## The Transition: CLI to Flutter

The transition involved refactoring the Phase 1 logic into a Phase 2 interface.



* **UI/UX Enhancement**: Static console tables were replaced with a Material 3 design system.
* **Logic Refinement**: The file-based storage from the CLI was upgraded to the `SharedPreferences` framework for better compatibility with web and mobile platforms.
* **Reporting Evolution**: The project moved from simple terminal printouts to high-fidelity PDF exports.
