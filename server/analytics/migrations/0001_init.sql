-- One row per send: the install's events numbered first_q..last_q, as JSON. A resend of the same head (a lost answer)
-- lands on the same key and only ever grows it.
CREATE TABLE batches (
	install TEXT NOT NULL,
	first_q INTEGER NOT NULL,
	last_q INTEGER NOT NULL,
	received INTEGER NOT NULL,
	v TEXT,
	os TEXT,
	body TEXT NOT NULL,
	PRIMARY KEY (install, first_q)
) WITHOUT ROWID;

-- An install's first day (UTC): its cohort.
CREATE TABLE installs (
	install TEXT PRIMARY KEY,
	first_day TEXT NOT NULL,
	os TEXT,
	v TEXT
) WITHOUT ROWID;

-- Each UTC day an install played: DAU and D1/D7/D30.
CREATE TABLE active_days (
	install TEXT NOT NULL,
	day TEXT NOT NULL,
	PRIMARY KEY (install, day)
) WITHOUT ROWID;
