# Save migrations: versions start at 1, steps run in order, and every version
# bump ships its step (ADR 0008).
extends GdUnitTestSuite


func test_migrate_applies_in_order() -> void:
	var migrations: Array[Callable] = [
		func(doc: Dictionary) -> Dictionary:
			doc["steps"] = "a"
			return doc,
		func(doc: Dictionary) -> Dictionary:
			doc["steps"] = str(doc["steps"]) + "b"
			return doc,
	]
	var start: Dictionary = { "version": 1, "payload": { } }
	var migrated: Dictionary = SaveStore.migrate(start, migrations, 3)
	assert_str(str(migrated["steps"])).is_equal("ab")
	assert_int(SaveStore.version_of(migrated)).is_equal(3)


func test_a_document_without_a_version_cannot_be_migrated() -> void:
	var migrations: Array[Callable] = [
		func(doc: Dictionary) -> Dictionary:
			return doc,
	]
	assert_dict(SaveStore.migrate({ "payload": { } }, migrations, 2)).is_empty()


func test_every_version_bump_ships_its_migration() -> void:
	assert_int(SaveStore.shipped_migrations().size()).is_equal(SaveStore.CURRENT_VERSION - 1)
