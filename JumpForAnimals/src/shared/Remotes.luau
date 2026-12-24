--!strict
-- El servidor crea los remotos; el cliente los espera.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = {}
local TIPOS = { Accion = "RemoteFunction", Estado = "RemoteEvent", Aviso = "RemoteEvent", Efecto = "RemoteEvent" }

local carpeta: Instance
if RunService:IsServer() then
	carpeta = Instance.new("Folder")
	carpeta.Name = "Remotes"
	for nombre, clase in TIPOS do
		local r = Instance.new(clase :: any) :: Instance
		r.Name = nombre
		r.Parent = carpeta
	end
	carpeta.Parent = ReplicatedStorage
else
	carpeta = ReplicatedStorage:WaitForChild("Remotes")
end
for nombre in TIPOS do
	(Remotes :: any)[nombre] = carpeta:WaitForChild(nombre)
end
return Remotes :: { Accion: RemoteFunction, Estado: RemoteEvent, Aviso: RemoteEvent, Efecto: RemoteEvent }
