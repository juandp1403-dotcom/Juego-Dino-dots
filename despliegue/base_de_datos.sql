-- Dino-dots: base de datos (PostgreSQL 13 o más nuevo). Se ejecuta una sola vez, en una base vacía.
BEGIN;

-- Catálogo fijo: el id de cada dino.
CREATE TABLE dinos (
	id_dino  SMALLINT PRIMARY KEY,
	dino     VARCHAR(20) NOT NULL UNIQUE,
	tipo     VARCHAR(10) NOT NULL
);

INSERT INTO dinos (id_dino, dino, tipo) VALUES
	(1, 'T-Rey', 'Fuego'),
	(2, 'Trice', 'Planta'),
	(3, 'Mozza', 'Agua'),
	(4, 'Veloraz', 'Fuego'),
	(5, 'Carnivex', 'Fuego'),
	(6, 'Dracobeast', 'Fuego'),
	(7, 'Ictiorey', 'Agua'),
	(8, 'Dunkletipus', 'Agua'),
	(9, 'Spirokraken', 'Agua'),
	(10, 'Parasiphon', 'Planta'),
	(11, 'Brontopress', 'Planta'),
	(12, 'Estegostrius', 'Planta'),
	(13, 'Saberbeast', 'Tierra'),
	(14, 'Mamuthus', 'Tierra'),
	(15, 'Arctodus', 'Tierra');

-- Los dinos que lleva cada jugador, en orden (hasta 5).
CREATE TABLE equipo (
	id_dinos  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
	dino_1    SMALLINT REFERENCES dinos,
	dino_2    SMALLINT REFERENCES dinos,
	dino_3    SMALLINT REFERENCES dinos,
	dino_4    SMALLINT REFERENCES dinos,
	dino_5    SMALLINT REFERENCES dinos
);

CREATE TABLE mochila (
	id_mochila   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
	pocion       INTEGER NOT NULL DEFAULT 0 CHECK (pocion >= 0),
	hierba_med   INTEGER NOT NULL DEFAULT 0 CHECK (hierba_med >= 0),
	superpocion  INTEGER NOT NULL DEFAULT 0 CHECK (superpocion >= 0),
	dinero       INTEGER NOT NULL DEFAULT 0 CHECK (dinero >= 0)
);

CREATE TABLE jugador (
	id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
	nombre      VARCHAR(8) NOT NULL,
	escenario   VARCHAR(40) NOT NULL,               -- por ejemplo: 2 Jefe Rosendo
	id_dinos    INTEGER NOT NULL UNIQUE REFERENCES equipo,
	id_mochila  INTEGER NOT NULL UNIQUE REFERENCES mochila,
	-- Clave secreta de la partida: evita que otro jugador con el mismo nombre la abra o la pise.
	codigo      UUID NOT NULL UNIQUE DEFAULT gen_random_uuid(),
	-- Lo que hace falta para seguir igual: a quién venció, dónde está, la vida y las estadísticas de sus dinos.
	avance      JSONB NOT NULL DEFAULT '{}',
	guardado    TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMIT;
