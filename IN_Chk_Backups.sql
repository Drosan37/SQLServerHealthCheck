-- Check last backup for DB
DECLARE
      @RetentionDays INT = 7
    , @RowNumber INT = 1;

WITH BackupHistory AS
(
    SELECT
          bs.database_name AS BackupName
        , bs.backup_start_date AS StartDate
        , bs.backup_finish_date AS StopDate
        , CASE bs.type
            WHEN 'D' THEN 'Database'
            WHEN 'L' THEN 'Log'
            WHEN 'I' THEN 'Differential'
            ELSE bs.type
          END AS BackupType
        , CAST(bs.backup_size / 1024.0 / 1024.0 AS NUMERIC(18,2)) AS [BackupSize (MB)]
        , bs.name AS BackupsetName
        , bs.user_name AS BackupUser
        , CASE bs.is_copy_only
            WHEN 1 THEN 'COPY_ONLY'
            ELSE 'REGULAR'
          END AS BackupMode
        , ROW_NUMBER() OVER
          (
              PARTITION BY bs.database_name, bs.type
              ORDER BY bs.backup_finish_date DESC, bs.backup_set_id DESC
          ) AS RowNum
    FROM msdb.dbo.backupset bs
    WHERE bs.backup_start_date >= DATEADD(DAY, -@RetentionDays, GETDATE())
)
SELECT
      BackupName
    , StartDate
    , StopDate
    , BackupType
    , BackupMode
    , BackupUser
    , [BackupSize (MB)]
    , BackupsetName
FROM BackupHistory
WHERE RowNum <= @RowNumber
ORDER BY
      BackupName
    , BackupType
    , StopDate DESC;
