-- The legacy record survives, gains exactly one matching owner, and keeps its retention anchor.
SELECT count(*) = 1 AND bool_and(link."createdAt" = obj."createdAt"
       AND (link."retainUntil" IS NULL OR link."retainUntil" > obj."createdAt"))
FROM mydb."StoredObject" obj
JOIN mydb."StoredObjectOwner" link
  ON (link."tenantId", link."objectId", link."ownerKind", link."ownerId") =
     (obj."tenantId", obj.id, obj."ownerKind", obj."ownerId")
WHERE obj."tenantId" = 'rh_' || :'run' || '_p_team'
  AND obj.id = 'rh_' || :'run' || '_media' AND obj.status = 'available'
  AND obj."ownerKind" = 'trace' AND obj."ownerId" = 'rh_' || :'run' || '_trace';
