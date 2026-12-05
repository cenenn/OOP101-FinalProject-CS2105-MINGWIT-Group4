# MINGWIT · Java backend

Open the folder containing `pom.xml` in VS Code. This is the Spring Boot project. For today's lesson you need only Java 21 and Maven. Flutter, an emulator and a running MySQL server are optional for this exercise.

## Java package layout

Classes are grouped by responsibility under `src/main/java/ph/mingwit/api`:

- [controller](src/main/java/ph/mingwit/api/controller): HTTP endpoints for authentication, reports, advisories, and news.
- [service](src/main/java/ph/mingwit/api/service): report processing and push delivery.
- [repository](src/main/java/ph/mingwit/api/repository): Spring Data database interfaces.
- [model](src/main/java/ph/mingwit/api/model): entities, roles, and [hazard types](src/main/java/ph/mingwit/api/model/hazards).
- [config](src/main/java/ph/mingwit/api/config): security configuration and admin account initialization.
- [exception](src/main/java/ph/mingwit/api/exception): shared API error handling.
- [util](src/main/java/ph/mingwit/api/util): coastal geography and source validation helpers.

[Mingwit.java](src/main/java/ph/mingwit/api/Mingwit.java) stays in the root package so Spring Boot discovers all subpackages. Each top-level Java type has its own file.

## First lesson · Follow one oil-spill report

A fisher in Mabini notices a sheen on the water and marks the report urgent. Which part of the program decides its review status?

1. Open [CoastalReport.java](src/main/java/ph/mingwit/api/model/CoastalReport.java). Find `private Status status`. In the constructor, every new report gets `PENDING_REVIEW`. An urgent report also gets a priority flag. Find `review(...)` and read down to `status = decision.status()`. The object checks the decision before changing its own field. This is **encapsulation**.
2. Open [CoastalHazard.java](src/main/java/ph/mingwit/api/model/hazards/CoastalHazard.java). Its abstract method `observationPrompt()` says what each type of hazard must provide. This is **abstraction**.
3. Open [OilSpillHazard.java](src/main/java/ph/mingwit/api/model/hazards/OilSpillHazard.java) and [BloomHazard.java](src/main/java/ph/mingwit/api/model/hazards/BloomHazard.java) side by side. Both use `extends CoastalHazard`. This is **inheritance**. Each supplies its own prompt using `@Override`.
4. Go back to `CoastalReport.view()`. The enum [Hazard.java](src/main/java/ph/mingwit/api/model/hazards/Hazard.java) selects the appropriate object. The report calls `guidance.observationPrompt()` through the parent type. Java uses the oil-spill object's method for a sheen and the bloom object's method for a possible red tide. This is **polymorphism**. The returned text goes into the API response's `prompt` field.

In VS Code, **Ctrl+P** opens a file by name and **Ctrl+Shift+O** jumps to a method in the current file.

## Make one change yourself

In the VS Code terminal, run this from the folder containing `pom.xml`.

```powershell
mvn "-Dtest=ReportModelTest" test
```

The two examples in [ReportModelTest.java](src/test/java/ph/mingwit/api/model/ReportModelTest.java) use the actual report classes. One checks the status before and after a review. The other checks the prompt in the report response. Both run in memory.

Try making the oil-spill prompt ask which direction the sheen is moving. Change the expected oil-spill sentence in the test first and run it. You should see one failure. Change the return text in `OilSpillHazard.java` to that same sentence and run the test again. Both examples should pass. You have just changed one hazard's behavior through its subclass.

## How this fits into Spring Boot

In connected mode the phone sends `POST /api/reports`. [ReportController.java](src/main/java/ph/mingwit/api/controller/ReportController.java) receives the JSON. [ReportService.java](src/main/java/ph/mingwit/api/service/ReportService.java) creates the report, checks nearby observations and calls [ReportRepository.java](src/main/java/ph/mingwit/api/repository/ReportRepository.java) to save it. Spring Data JPA maps the Java entity to MySQL. In the phone's practice mode the demonstration runs locally.

Run `mvn test` for the full suite. It uses an in-memory H2 database and exercises the Spring endpoints. To run the service with MySQL, follow the Windows setup guide supplied with MINGWIT, then run `mvn spring-boot:run` here. The Postman collection lets you register a test fisher and submit a report from your laptop.
