--!strict
if not game:IsLoaded() then
	game.Loaded:Wait()
end
require(script.WorldController).iniciar()
require(script.AnimalController).iniciar()
require(script.JumpController).iniciar()
require(script.UIController).iniciar()
