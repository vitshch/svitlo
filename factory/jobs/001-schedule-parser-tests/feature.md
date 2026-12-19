# Schedule parser tests

Unit tests for Schedule.fromJson and Schedule.fromText: the plain API array, the proxy's {"days": [...]} wrapper, a queue that is missing from the response, an interval that crosses midnight, and malformed input (wrong types, missing fields) returning null or skipping the entry instead of crashing.
