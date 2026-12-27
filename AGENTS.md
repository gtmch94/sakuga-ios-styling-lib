# SakugaSwift contributor guidance

Read PORTING-PLAYBOOK.md before changing a component and COMPONENT-INVENTORY.md
before choosing a task. This repository is self-contained for library work.
Do not require a client app checkout, private session document or
machine-specific path to understand, build or test the package.

Put reusable controls, effect geometry and package tests here. Keep application
semantics, navigation, network behavior and client-specific fixtures in the
client repository. Use Examples/SakugaButtonDemo as the visual harness.

At every step, check what a lower-capability contributor could miss. Add a
concrete verification rule to the playbook when a repeatable gap appears, and
record the source review, implementation, tests, visual evidence and release
decision in SESSION_LOG.md.
