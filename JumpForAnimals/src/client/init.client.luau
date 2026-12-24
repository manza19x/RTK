--!strict
if not game:IsLoaded() then
	game.Loaded:Wait()
end
require(script.Calidad).iniciar()
require(script.WorldController).iniciar()
require(script.SurfaceController).iniciar()
require(script.DecorController).iniciar()
require(script.AnimalController).iniciar()
require(script.JumpController).iniciar()
require(script.CompanionController).iniciar()
require(script.EventController).iniciar()
require(script.TutorialController).iniciar() -- antes que la interfaz, para no perder el primer estado
require(script.UIController).iniciar()
