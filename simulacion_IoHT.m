function simulacion_IoHT
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%% SIMULACION IoHT - M/M/c/K %%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%
% Se resuelve la red de colas de dos formas:
%   - modelo analitico (cada estacion es una M/M/c/K en estacionario)
%   - simulacion de eventos discretos (siguiendo cada mensaje, como JMT)
% y se sacan las figuras 3 (escenario A) y 4 (escenario B).

close all


% Parametros del modelo (tablas 2, 3 y 4 del paper)

% nota: el eje x del paper pone 0.010 ... 0.024 pero todas las graficas
% cuadran con una tasa real por habitacion de 0.01 a 0.03
lambdas = linspace(0.01, 0.03, 10);                                   % msg/ms
etiquetas_paper = [0.010 0.011 0.012 0.013 0.015 0.016 0.018 0.019 0.021 0.024];

par.n_habitaciones = 6;
par.planta = [1 1 1 2 2 2];       % planta de cada habitacion
par.delay_planta = [6 12];        % delay edge-fog de cada planta (ms)
par.delay_fog_cloud = 2000;       % ms

par.S_edge = 5;    par.K_edge = 50;     % edge device: M/M/1/50
par.S_fog = 30;    par.K_fog = 250;     par.c_fog = 2;
par.S_cloud = 50;  par.K_cloud = 5000;

% el gateway fog-cloud manda la mitad de mensajes al cloud y la otra
% mitad al fog client
par.p_cloud = 0.5;

% duracion de la simulacion. El buffer del cloud (5000) tarda mucho en
% llenarse cerca de la saturacion, por eso hace falta tanto tiempo
par.T_total = 5e6;              % ms
par.T_calentamiento = 2e6;      % lo que se descarta al principio

% cada punto se simula n_rep veces con semillas distintas y se saca la
% media y el intervalo de confianza. Ojo: tarda n_rep veces mas
par.n_rep = 10;
par.confianza = 0.95;

simular = true;                 % false -> solo el analitico
rng(2021)


fprintf('\n\n')
disp('%%%%%%%%%%%%%%%%%% SIMULACION IoHT %%%%%%%%%%%%%%%%%%');
disp('%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%');
fprintf('\n\n')


% Apartado 1 - Escenario A: variamos el numero de fog nodes (cloud con 4 cores)
fprintf('\n')
disp('%%%%%%%%%%%%%%%%%% Escenario A %%%%%%%%%%%%%%%%%%');
disp('%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%');

fog_nodes = [1 2 3 4];
cores_cloud = [4 4 4 4];

[anaA, simA, icA] = barrido(fog_nodes, cores_cloud, lambdas, par, simular);

leyendaA = {'1 Fog Nodes', '2 Fog Nodes', '3 Fog Nodes', '4 Fog Nodes'};
graficas(anaA, simA, icA, lambdas, leyendaA, 'Figura 3 - Escenario A (variacion de fog nodes)')


% Apartado 2 - Escenario B: variamos los cores de la VM del cloud (3 fog nodes)
fprintf('\n')
disp('%%%%%%%%%%%%%%%%%% Escenario B %%%%%%%%%%%%%%%%%%');
disp('%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%');

fog_nodes = [3 3 3 3];
cores_cloud = [1 2 3 4];

[anaB, simB, icB] = barrido(fog_nodes, cores_cloud, lambdas, par, simular);

leyendaB = {'1 Cloud VM Cores', '2 Cloud VM Cores', '3 Cloud VM Cores', '4 Cloud VM Cores'};
graficas(anaB, simB, icB, lambdas, leyendaB, 'Figura 4 - Escenario B (variacion de cores del cloud)')


% Apartado 3 - Comparar con los valores que da el paper en el texto
% (k = posicion del punto en el eje x, de 1 a 10)
fprintf('\n')
disp('%%%%%%%%%%%%%%%%%% Comparacion con el paper %%%%%%%%%%%%%%%%%%');
disp('%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%');

fprintf('%-45s %10s %10s %22s\n', '', 'paper', 'analitico', 'simulado (IC 95%)')

% escenario A (fila = n de fog nodes)
comparar('A  Fog MRT, 3 fog nodes, k=1',        46,   anaA.FogMRT(3,1),      simA.FogMRT(3,1), icA.FogMRT(3,1))
comparar('A  Fog MRT, 3 fog nodes, k=10',      174,   anaA.FogMRT(3,10),     simA.FogMRT(3,10), icA.FogMRT(3,10))
comparar('A  Fog MRT, 1 fog node saturado',   3700,   anaA.FogMRT(1,10),     simA.FogMRT(1,10), icA.FogMRT(1,10))
comparar('A  Cloud MRT, 1 fog node',          5800,   anaA.CloudMRT(1,5),    simA.CloudMRT(1,5), icA.CloudMRT(1,5))
comparar('A  Cloud util, 1 fog node (%)',       40,   anaA.CloudUtil(1,10),  simA.CloudUtil(1,10), icA.CloudUtil(1,10))
comparar('A  Cloud util, 2 fog nodes (%)',      80,   anaA.CloudUtil(2,10),  simA.CloudUtil(2,10), icA.CloudUtil(2,10))
comparar('A  Throughput, 1 fog node',        0.066,   anaA.Throughput(1,10), simA.Throughput(1,10), icA.Throughput(1,10))
comparar('A  Throughput, 2 fog nodes',        0.14,   anaA.Throughput(2,10), simA.Throughput(2,10), icA.Throughput(2,10))

% escenario B (fila = n de cores del cloud)
comparar('B  Cloud MRT, 1 core',            250000,   anaB.CloudMRT(1,5),    simB.CloudMRT(1,5), icB.CloudMRT(1,5))
comparar('B  Cloud MRT, 3 cores, k=6',       84800,   anaB.CloudMRT(3,6),    simB.CloudMRT(3,6), icB.CloudMRT(3,6))
comparar('B  Cloud MRT, 4 cores, k=6',        2154,   anaB.CloudMRT(4,6),    simB.CloudMRT(4,6), icB.CloudMRT(4,6))
comparar('B  Throughput, 1 core, k=10',     0.1101,   anaB.Throughput(1,10), simB.Throughput(1,10), icB.Throughput(1,10))
comparar('B  Throughput, 2 cores, k=10',    0.1297,   anaB.Throughput(2,10), simB.Throughput(2,10), icB.Throughput(2,10))
comparar('B  Throughput, 3 cores, k=10',    0.1493,   anaB.Throughput(3,10), simB.Throughput(3,10), icB.Throughput(3,10))
comparar('B  Throughput, 4 cores, k=10',    0.1691,   anaB.Throughput(4,10), simB.Throughput(4,10), icB.Throughput(4,10))
comparar('B  Drop rate, 1 core, k=10',        0.07,   anaB.DropRate(1,10),   simB.DropRate(1,10), icB.DropRate(1,10))
comparar('B  Drop rate, 2 cores, k=10',       0.05,   anaB.DropRate(2,10),   simB.DropRate(2,10), icB.DropRate(2,10))
comparar('B  Drop rate, 3 cores, k=10',       0.03,   anaB.DropRate(3,10),   simB.DropRate(3,10), icB.DropRate(3,10))

save('resultados_IoHT.mat', 'anaA', 'simA', 'icA', 'anaB', 'simB', 'icB', 'lambdas', 'etiquetas_paper', 'par')
fprintf('\nResultados guardados en resultados_IoHT.mat\n')

end




%***********************************
% funciones

function [ana, sim, ic] = barrido(fog_nodes, cores_cloud, lambdas, par, simular)
% recorre las 4 configuraciones y las 10 tasas de llegada
% sim = media de las replicas, ic = semiancho del intervalo de confianza

metricas = {'FogMRT','CloudMRT','FogUtil','CloudUtil','EdgeUtil','NumMsgs','Throughput','DropRate'};
for m = 1:numel(metricas)
    ana.(metricas{m}) = nan(numel(fog_nodes), numel(lambdas));
    sim.(metricas{m}) = nan(numel(fog_nodes), numel(lambdas));
    ic.(metricas{m})  = nan(numel(fog_nodes), numel(lambdas));
end

t = t_student(par.n_rep, par.confianza);

for i = 1:numel(fog_nodes)
    for k = 1:numel(lambdas)

        a = modelo_analitico(lambdas(k), fog_nodes(i), cores_cloud(i), par);
        for m = 1:numel(metricas)
            ana.(metricas{m})(i,k) = a.(metricas{m});
        end

        if simular
            % cada replica usa numeros aleatorios distintos (el rng sigue avanzando)
            valores = nan(par.n_rep, numel(metricas));
            for r = 1:par.n_rep
                s = simular_red(lambdas(k), fog_nodes(i), cores_cloud(i), par);
                for m = 1:numel(metricas)
                    valores(r,m) = s.(metricas{m});
                end
            end
            for m = 1:numel(metricas)
                sim.(metricas{m})(i,k) = mean(valores(:,m));
                ic.(metricas{m})(i,k)  = t * std(valores(:,m)) / sqrt(par.n_rep);
            end
            fprintf('fog=%d cores=%d lambda=%.4f -> FogMRT %7.1f +- %.1f  CloudMRT %9.1f +- %.1f  X %.4f +- %.4f\n', ...
                fog_nodes(i), cores_cloud(i), lambdas(k), sim.FogMRT(i,k), ic.FogMRT(i,k), ...
                sim.CloudMRT(i,k), ic.CloudMRT(i,k), sim.Throughput(i,k), ic.Throughput(i,k))
        else
            fprintf('fog=%d cores=%d lambda=%.4f -> FogMRT %7.1f  CloudMRT %9.1f  X %.4f  drop %.4f\n', ...
                fog_nodes(i), cores_cloud(i), lambdas(k), a.FogMRT, a.CloudMRT, a.Throughput, a.DropRate)
        end
    end
end
end


function t = t_student(n, confianza)
% valor de la t de Student con n-1 grados de libertad para el IC

if exist('tinv', 'file')
    t = tinv(1 - (1 - confianza) / 2, n - 1);
else
    % nota: sin la toolbox de estadistica usamos la tabla del 95 %
    tabla = [12.706 4.303 3.182 2.776 2.571 2.447 2.365 2.306 2.262 2.228 ...
             2.201 2.179 2.160 2.145 2.131 2.120 2.110 2.101 2.093 2.086];
    t = tabla(min(n - 1, numel(tabla)));
end
end


function res = modelo_analitico(lambda, n_fog, c_cloud, par)
% cada estacion es una M/M/c/K y le entra lo que sale de la anterior

edge = mmck_analitica(lambda, par.S_edge, 1, par.K_edge);
sale_edge = par.n_habitaciones * edge.X;

fog = mmck_analitica(sale_edge / n_fog, par.S_fog, par.c_fog, par.K_fog);
sale_fog = n_fog * fog.X;

entra_cloud = par.p_cloud * sale_fog;
cloud = mmck_analitica(entra_cloud, par.S_cloud, c_cloud, par.K_cloud);

% todas las habitaciones tienen la misma lambda -> delay medio de las plantas
delay_medio = mean(par.delay_planta(par.planta));

res.FogMRT    = edge.W + delay_medio + fog.W;
res.CloudMRT  = res.FogMRT + par.delay_fog_cloud + cloud.W;
res.FogUtil   = 100 * fog.U;
res.CloudUtil = 100 * cloud.U;
res.EdgeUtil  = 100 * edge.U;

% mensajes en colas + mensajes "viajando" por los delays
res.NumMsgs = par.n_habitaciones * edge.L + sale_edge * delay_medio + n_fog * fog.L ...
            + entra_cloud * par.delay_fog_cloud + cloud.L;

res.Throughput = (1 - par.p_cloud) * sale_fog + cloud.X;
res.DropRate   = par.n_habitaciones * lambda * edge.pb + sale_edge * fog.pb + entra_cloud * cloud.pb;
end


function q = mmck_analitica(lambda, S, c, K)
% formulas de la M/M/c/K en estacionario

mu = 1 / S;
a = lambda / mu;
n = (0:K)';

% nota: con K=5000 a^n/n! se sale de rango, asi que se trabaja con logaritmos
logp = zeros(K+1, 1);
logp(n <= c) = n(n <= c) * log(a) - gammaln(n(n <= c) + 1);
logp(n > c)  = c * log(a) - gammaln(c + 1) + (n(n > c) - c) * log(a / c);

p = exp(logp - max(logp));
p = p / sum(p);

q.pb = p(end);                 % prob. de que este llena (bloqueo)
q.L  = sum(n .* p);            % mensajes medios en la estacion
q.X  = lambda * (1 - q.pb);    % throughput
q.W  = q.L / q.X;              % tiempo de respuesta (Little)
q.U  = q.X / (c * mu);         % utilizacion de cada servidor
end


function res = simular_red(lambda, n_fog, c_cloud, par)
% simulacion de eventos discretos de la red de la figura 2
%
% como la red siempre va hacia delante (edge -> fog -> cloud) y las colas
% son FIFO, se puede simular una estacion entera, pasar los tiempos de
% salida a la siguiente, y asi hasta el final

T  = par.T_total;
T0 = par.T_calentamiento;

% llegadas Poisson de cada habitacion
nacimiento = [];
habitacion = [];
for h = 1:par.n_habitaciones
    t = cumsum(-log(rand(ceil(1.2*lambda*T) + 100, 1)) / lambda);
    t = t(t <= T);
    nacimiento = [nacimiento; t];
    habitacion = [habitacion; h * ones(numel(t), 1)];
end

n = numel(nacimiento);
salida  = nan(n, 1);      % cuando llega al sink o cuando se pierde
destino = zeros(n, 1);    % 1 = fog client, 2 = cloud client
perdido = false(n, 1);
llega_fog = nan(n, 1);
sale_fog  = nan(n, 1);

% edge devices + delay edge-fog
uso_edge = zeros(par.n_habitaciones, 1);
for h = 1:par.n_habitaciones
    id = find(habitacion == h);
    [fin, ini, ok] = cola_mmck(nacimiento(id), 1, par.K_edge, par.S_edge);
    uso_edge(h) = ocupacion(ini, fin, 1, T0, T);

    perdido(id(~ok)) = true;
    salida(id(~ok)) = nacimiento(id(~ok));

    d = par.delay_planta(par.planta(h));
    llega_fog(id(ok)) = fin(ok) - d * log(rand(sum(ok), 1));
end

% gateway edge-fog: cada mensaje va a un fog node al azar
vivos = find(~perdido);
nodo = randi(n_fog, numel(vivos), 1);
uso_fog = zeros(n_fog, 1);
for f = 1:n_fog
    id = vivos(nodo == f);
    [~, orden] = sort(llega_fog(id));
    id = id(orden);

    [fin, ini, ok] = cola_mmck(llega_fog(id), par.c_fog, par.K_fog, par.S_fog);
    uso_fog(f) = ocupacion(ini, fin, par.c_fog, T0, T);

    perdido(id(~ok)) = true;
    salida(id(~ok)) = llega_fog(id(~ok));
    sale_fog(id(ok)) = fin(ok);
end

% gateway fog-cloud: mitad al fog client, mitad al cloud
vivos = find(~perdido);
al_cloud = rand(numel(vivos), 1) < par.p_cloud;

id = vivos(~al_cloud);
destino(id) = 1;
salida(id) = sale_fog(id);

% delay fog-cloud + VM del cloud
id = vivos(al_cloud);
llega_cloud = sale_fog(id) - par.delay_fog_cloud * log(rand(numel(id), 1));
[llega_cloud, orden] = sort(llega_cloud);
id = id(orden);

[fin, ini, ok] = cola_mmck(llega_cloud, c_cloud, par.K_cloud, par.S_cloud);
uso_cloud = ocupacion(ini, fin, c_cloud, T0, T);

perdido(id(~ok)) = true;
salida(id(~ok)) = llega_cloud(~ok);
destino(id(ok)) = 2;
salida(id(ok)) = fin(ok);

% metricas, solo con los mensajes que nacen despues del calentamiento
v = nacimiento >= T0;
duracion = T - T0;
tiempo = salida - nacimiento;

res.FogMRT     = mean(tiempo(v & destino == 1));
res.CloudMRT   = mean(tiempo(v & destino == 2));
res.FogUtil    = 100 * mean(uso_fog);
res.CloudUtil  = 100 * uso_cloud;
res.EdgeUtil   = 100 * mean(uso_edge);
res.NumMsgs    = sum(tiempo(v)) / duracion;          % ley de Little
res.Throughput = sum(v & destino > 0) / duracion;
res.DropRate   = sum(v & perdido) / duracion;
end


function [fin, inicio, aceptado] = cola_mmck(llegada, c, K, S)
% cola FIFO con c servidores, capacidad total K y servicio exponencial
% de media S. Las llegadas tienen que venir ordenadas.

n = numel(llegada);
fin = nan(n, 1);
inicio = nan(n, 1);
aceptado = false(n, 1);
servicio = -S * log(rand(n, 1));

libre = zeros(c, 1);           % cuando queda libre cada servidor
en_servicio = -inf(c, 1);      % hora de salida de los que ya estan siendo atendidos

% inicios y salidas de los aceptados, en orden. Los que van desde
% "primero" hasta "n_acept" todavia estan esperando en la cola
ini_acept = zeros(n, 1);
fin_acept = zeros(n, 1);
n_acept = 0;
primero = 1;

for i = 1:n
    t = llegada(i);

    % los que ya han empezado a ser atendidos pasan a "en servicio"
    while primero <= n_acept && ini_acept(primero) <= t
        [~, j] = min(en_servicio);
        en_servicio(j) = fin_acept(primero);
        primero = primero + 1;
    end

    esperando = n_acept - primero + 1;
    atendiendo = sum(en_servicio > t);

    % estacion llena -> el mensaje se pierde
    if esperando + atendiendo >= K
        continue
    end

    [hora_libre, j] = min(libre);
    inicio(i) = max(t, hora_libre);
    fin(i) = inicio(i) + servicio(i);
    libre(j) = fin(i);
    aceptado(i) = true;

    n_acept = n_acept + 1;
    ini_acept(n_acept) = inicio(i);
    fin_acept(n_acept) = fin(i);
end
end


function u = ocupacion(inicio, fin, c, T0, T)
% fraccion del tiempo que estan ocupados los servidores entre T0 y T
ok = ~isnan(fin);
u = sum(max(0, min(fin(ok), T) - max(inicio(ok), T0))) / (c * (T - T0));
end


function graficas(ana, sim, ic, x, leyenda, titulo)
% linea continua con marcadores y barras de error = simulacion (media +- IC),
% discontinua = analitico

figure('Name', titulo, 'Position', [100 50 1000 1100])

subgrafica(1, x, ana.FogMRT,     sim.FogMRT,     ic.FogMRT,     '(a) Fog Client MRT',   'Fog Client MRT (ms)')
legend(leyenda, 'Location', 'northwest')
subgrafica(2, x, ana.CloudMRT,   sim.CloudMRT,   ic.CloudMRT,   '(b) Cloud Client MRT', 'Cloud Client MRT (ms)')
subgrafica(3, x, ana.FogUtil,    sim.FogUtil,    ic.FogUtil,    '(c) Fog Utilization',  'Fog Utilization (%)')
subgrafica(4, x, ana.CloudUtil,  sim.CloudUtil,  ic.CloudUtil,  '(d) Cloud Utilization','Cloud Utilization (%)')
subgrafica(5, x, ana.EdgeUtil,   sim.EdgeUtil,   ic.EdgeUtil,   '(e) Edge Utilization', 'Edge Utilization (%)')
subgrafica(6, x, ana.NumMsgs,    sim.NumMsgs,    ic.NumMsgs,    '(f) System Number of Messages', 'Number of Messages')
subgrafica(7, x, ana.Throughput, sim.Throughput, ic.Throughput, '(g) Throughput',       'Throughput (msg/ms)')
subgrafica(8, x, ana.DropRate,   sim.DropRate,   ic.DropRate,   '(h) Drop Rate',        'Drop Rate (msg/ms)')

sgtitle(titulo)
end


function subgrafica(pos, x, ana, sim, ic, titulo, etiqueta_y)
colores = [0 0 1; 0 0.7 0; 1 0 0; 0 0 0];
marcas = '^dso';

subplot(4, 2, pos)
hold on
grid on

for i = 1:size(ana, 1)
    if all(isnan(sim(i,:)))
        y = ana(i,:);        % si no se ha simulado, pintamos el analitico
        e = zeros(size(y));
    else
        y = sim(i,:);
        e = ic(i,:);
    end
    errorbar(x, y, e, ['-' marcas(i)], 'Color', colores(i,:), 'MarkerFaceColor', colores(i,:), 'MarkerSize', 4)
end
for i = 1:size(ana, 1)
    plot(x, ana(i,:), '--', 'Color', colores(i,:), 'HandleVisibility', 'off')
end

xlabel('Arrival Rate por habitacion (msg/ms)')
ylabel(etiqueta_y)
title(titulo)
end


function comparar(texto, paper, analitico, simulado, ic)
fprintf('%-45s %10.4g %10.4g %10.4g +- %-8.3g\n', texto, paper, analitico, simulado, ic)
end


