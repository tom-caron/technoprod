IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'dbo')
BEGIN
    EXEC('CREATE SCHEMA dbo');
END;
GO

IF OBJECT_ID('dbo.commandes', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.commandes (
        id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
        client_id NVARCHAR(100) NOT NULL,
        montant DECIMAL(10, 2) NOT NULL,
        statut NVARCHAR(30) NOT NULL,
        date_creation DATETIME2 NOT NULL
    );
END;
GO

CREATE INDEX IX_commandes_statut_montant
ON dbo.commandes (statut, montant);
GO
