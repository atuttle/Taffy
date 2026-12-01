component extends="taffy.core.resource" taffy_uri="/broken" {

	// Spends time, then fails, so Taffy skips it.
	sleep(100);
	throw(message="BrokenResource failed to start", type="Taffy.Test.StartupFailure");

}
