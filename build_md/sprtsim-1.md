```@meta
EditURL = "../literate/sprtsim-1.jl"
```

packages

````@example sprtsim-1
using Pkg
Pkg.activate(@__DIR__)
Pkg.instantiate()

using Random, Distributions, Printf, Plots
````

using PrettyTables, StatsBase ? need these?

````@example sprtsim-1
Random.seed!(1996)
````

# Sequential Probability Ratio Test Example: Ordnance Testing Simulation

This program simulates the ordnance testing problem faced by Schuyler.

Imagine you are testing armored plates. You have 500 lots with 1000 armored plates each. You want to test the plates to get a reasonable amount of confidence as to which lots are good and which are bad using the least amount of resources.

Why the sequential probability ratio test?

You begin the process by specifying your priors and risk tolerance. Here your risk tolerance represents the rate of type I and type II error you deem acceptable.

First specify the defective rates that makes a lot "good" or "bad;" for example, if a lot has a defective rate of 5% or less that might be considered good and a lot with a rate of more than 10% would be considered bad. The gap between is the marginal indifference region. The good and bad defective rates become the paramters for the null and alternative hypotheses respectively. Make slidey thing!!

````@example sprtsim-1
H_0 = .05
H_1 = .10
````

Next, specify the error tolerance levels, α and β.
α is defined as the acceptable odds of rejecting a lot as bad that was actually good (type I error).
β is the acceptable odds of accepting a good lot when it was actually bad (type II error).

````@example sprtsim-1
α = .3
β = .2
````

Using this information, we can construct our lower and upper bounds, called a and b, for the decision rule. At each stage of the experiment, we will test to see if the cumulative likelihoods of H_i given X_n crosses one of these thresholds. If lower bound a is crossed, accept H_0. If upper bound b is crossed, accept H_1.

````@example sprtsim-1
a = log(β/(1-α))
b = log((1-β)/α)
````

(Include intuition for functional form of A and B? Or at least socratic questions from Chat gpt?)

At each stage of experimentation, the following will happen:
1. a sample will be drawn
2. probability ratio will be calculated using the formula
3. A decision will be made:
  - If S < a, accept H_0 and end the experiment.
  - If S > b, accept H_1 and end the experiment.
  - If a < S < b, continue the experiment; repeat this procedure for the next stage.

we will specify a true defective rate for our lot, p_true, and the lot size, n.

````@example sprtsim-1
p_true = .12
N = 500
````

### 1. generate a sample

````@example sprtsim-1
x_1 = rand(Bernoulli(p_true))
k = 0
n = 0
````

### 2. calculate the ratio of likelihoods.
In this case, since we are sampling from bernoulli data without replacement, we should be using a hypergeometric distribution like true purists. However, since the ratio of sample size to population size is so small, the binomial distribution works well as an approximation and is mathematically simpler - so smother the purist, we're using a binomial distribution *cries silently*. The binomial liklihood distribution math:

````@example sprtsim-1
k += x_1
n += 1
S_1 = k*log(H_1/H_0) + (n-k)*log((1-H_1)/(1-H_0))
````

A note on the likelihood ratio math: the likelihood function for a bernouli random variable following a binomial distribution is
$$ \binonm{n}{k}θ^k(1-θ)^{n-k} $$
where n is the sample size, k is the number of successes, θ is the probability of a success - in our case, the probability of an armored plate being defective. θ is the defective rates under the null and alternative hypotheses.
$$ log(\frac{\binom{n}{k}H_1^k(1-H_1)^{n-k}}{\binom{n}{k}H_0^k(1-H_0)^{n-k}}) $$
we can cancel out the binomial coefficient in the numerator and denominator so our log likelihood ratio becomes
$$ log(\frac{H_1^k(1-H_1)^{n-k}}{H_0^k(1-H_0)^{n-k}}) $$
We can now transform it using special log math rules into
$$ klog(\frac{H_1}{H_0}) + (n-k)log(\frac{1-H_1}{1-H_0}) $$

### 3. decide

````@example sprtsim-1
if S_1 < a
    println("end experiment: accept H_0")
elseif S_1 > b
    println("end experiment: accept H_1")
else
    println("continue experiment!")
end
````

Note that the sequential updating at each stage of the experiment is just Bayes' rule. At stage 2 of the experiment, S_1 becomes your prior and the stage 2 draw s_2 is used to calculate the new likelihood ratio and S_2 becomes the Bayesian posterior wa bam Bayes rule:

````@example sprtsim-1
x_2 = rand(Bernoulli(p_true))
k += s_2
n += 1
S_2 = S_1 + log((H_0^k*(H_0^(k-1)))/(H_1^k*(H_1^(k-1))))
````

Because we are taking the log of things, we can add them instead of multiplying and it becomes a cumulative sum of liklihood ratios under states of the world H_0 and H_1 given the observed data X: S_n = S_{n-1} + log(\frac{L(H_0;X)}{L(H_1;X)}).

Now that the mechanics of what each stage of the experiment looks like are understood, we can proceed with the entire experiment. The code below uses the hypotheses, error tolerance levels, upper and lower bounds, p_true and sample size specified above. It will draw samples until the stopping rule kicks in. The output will describe the number of draws and the decision reached for the lot being sampled from.

````@example sprtsim-1
function single_lot_sequential_test(H_0,H_1, a, b, p_true, N)

    S_path = Float64[]
    S = 0.0
    push!(S_path, S)

    k = 0
    decision = nothing

    for i in 1:N
        x = rand(Bernoulli(p_true))
        k += x
        S += x*log(H_1/H_0) + (1-x)*log((1-H_1)/(1-H_0))
        push!(S_path, S)
        if S <= a
            decision = "end experiment: accept H_0"
            break
        elseif S >= b
            decision = "end experiment: accept H_1"
            break
        end
    end

    S_number = length(S_path) - 1

    return S_path, decision, S_number
end

single_lot_sequential_test(H_0,H_1, a, b, p_true, N)
````

The plot below shows the path of the likelihood ratio at each stage of the experiment.

````@example sprtsim-1
plot(S_path, lw=1, alpha=0.6, title = "Sequential ordnance testing", xlabel = "Stage of experiment", ylabel="log-likelihood ratio S_n", label="SPRT path")
hline!([b], label="Upper bound")
hline!([a], label="Lower bound")
````

Now lets run the sequential ratio test 500 times under the same true defective rate and see how many times the decision rule commits type I and type II error

for z in 1:Z
    S_path,_,_, = single_lot_sequential_test(params)
    push!(S_paths, S_path)
end

plot(S_paths, lw=1, alpha=0.6, title = "Sequential ordnance testing", xlabel = "Stage of experiment", ylabel="log-likelihood ratio S_n", label="SPRT path")
hline!([b], label="Upper bound")
hline!([a], label="Lower bound")

Compare this with other methods!! Fixed sample size. How would this compare with fixed sample size?

to do: fix the multiple paths plot. Clean up descriptions of stuff. Figure out how to build stuff from this. Looking groovy my dude.

---

*This page was generated using [Literate.jl](https://github.com/fredrikekre/Literate.jl).*

